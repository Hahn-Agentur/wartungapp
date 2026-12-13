import { Router, type RequestHandler } from 'express';
import { z } from 'zod';

import { aktuellerBenutzer } from '../auth/middleware.js';
import type { Database } from '../db/pool.js';
import { asyncHandler, HttpError, validiere } from '../lib/http.js';

const kundeIdFeld = z.string().uuid().nullable().optional();

const berichtSchema = z.object({
  kundeId: kundeIdFeld,
  kundeName: z.string().trim().min(1),
  bereichName: z.string().trim().min(1),
  kundeNummer: z.string().default(''),
  zeitraumVon: z.coerce.date().nullable().optional(),
  zeitraumBis: z.coerce.date().nullable().optional(),
  erstelltAm: z.coerce.date().optional(),
  daten: z.record(z.string(), z.unknown()).default({}),
});

const listenSchema = z.object({
  kundeId: kundeIdFeld,
  von: z.coerce.date().optional(),
  bis: z.coerce.date().optional(),
});

const idSchema = z.string().uuid();

function berichtMetaZuApi(
  zeile: Record<string, unknown>,
): Record<string, unknown> {
  return {
    id: zeile.id,
    kundeId: zeile.kunde_id,
    kundeName: zeile.kunde_name,
    bereichName: zeile.bereich_name,
    kundeNummer: zeile.kunde_nummer,
    zeitraumVon: zeile.zeitraum_von,
    zeitraumBis: zeile.zeitraum_bis,
    erstelltAm: zeile.erstellt_am,
    erstelltVon: zeile.erstellt_von,
    revision: zeile.revision,
  };
}

function berichtZuApi(zeile: Record<string, unknown>): Record<string, unknown> {
  return { ...berichtMetaZuApi(zeile), daten: zeile.daten };
}

/**
 * Wartungsberichte.
 *
 * Berichte werden vollständig auf dem Client erzeugt und als Snapshot
 * (`daten`) abgelegt. Die Liste liefert nur Metadaten (ohne `daten`) und lässt
 * sich nach Kunde und Erstellzeitraum filtern; den vollen Bericht liefert
 * `GET /api/berichte/:id`. Admin sieht/löscht alle, Techniker nur eigene.
 */
export function erzeugeBerichteRouter(
  db: Database,
  auth: RequestHandler,
): Router {
  const router = Router();
  router.use('/api', auth);

  router.get(
    '/api/berichte',
    asyncHandler(async (req, res) => {
      const benutzer = aktuellerBenutzer(res);
      const filter = validiere(listenSchema, req.query);

      const bedingungen = ['geloescht_am IS NULL'];
      const werte: unknown[] = [];

      if (benutzer.rolle !== 'admin') {
        werte.push(benutzer.id);
        bedingungen.push(`erstellt_von = $${werte.length}`);
      }

      if (filter.kundeId) {
        werte.push(filter.kundeId);
        bedingungen.push(`kunde_id = $${werte.length}`);
      }

      if (filter.von) {
        werte.push(filter.von);
        bedingungen.push(`erstellt_am >= $${werte.length}`);
      }

      if (filter.bis) {
        werte.push(filter.bis);
        bedingungen.push(`erstellt_am < $${werte.length}`);
      }

      const { rows } = await db.query<Record<string, unknown>>(
        `SELECT id, kunde_id, kunde_name, bereich_name, kunde_nummer,
                zeitraum_von, zeitraum_bis, erstellt_am, erstellt_von, revision
           FROM app.berichte
          WHERE ${bedingungen.join(' AND ')}
          ORDER BY erstellt_am DESC`,
        werte,
      );

      res.json(rows.map(berichtMetaZuApi));
    }),
  );

  router.get(
    '/api/berichte/:id',
    asyncHandler(async (req, res) => {
      const benutzer = aktuellerBenutzer(res);
      const id = validiere(idSchema, req.params.id);

      const { rows } = await db.query<Record<string, unknown>>(
        `SELECT * FROM app.berichte
          WHERE id = $1 AND geloescht_am IS NULL`,
        [id],
      );

      const zeile = rows[0];

      if (!zeile) {
        throw new HttpError(404, 'Bericht nicht gefunden');
      }

      if (benutzer.rolle !== 'admin' && zeile.erstellt_von !== benutzer.id) {
        throw new HttpError(403, 'Kein Zugriff auf diesen Bericht');
      }

      res.json(berichtZuApi(zeile));
    }),
  );

  router.post(
    '/api/berichte',
    asyncHandler(async (req, res) => {
      const benutzer = aktuellerBenutzer(res);
      const eingabe = validiere(berichtSchema, req.body);

      const { rows } = await db.query<Record<string, unknown>>(
        `INSERT INTO app.berichte
           (kunde_id, kunde_name, bereich_name, kunde_nummer, zeitraum_von,
            zeitraum_bis, erstellt_am, daten, erstellt_von)
         VALUES ($1, $2, $3, $4, $5, $6, COALESCE($7, now()), $8, $9)
         RETURNING *`,
        [
          eingabe.kundeId ?? null,
          eingabe.kundeName,
          eingabe.bereichName,
          eingabe.kundeNummer,
          eingabe.zeitraumVon ?? null,
          eingabe.zeitraumBis ?? null,
          eingabe.erstelltAm ?? null,
          eingabe.daten,
          benutzer.id,
        ],
      );

      res.status(201).json(berichtZuApi(rows[0]!));
    }),
  );

  router.delete(
    '/api/berichte/:id',
    asyncHandler(async (req, res) => {
      const benutzer = aktuellerBenutzer(res);
      const id = validiere(idSchema, req.params.id);

      const { rows } = await db.query<{ erstellt_von: string | null }>(
        `SELECT erstellt_von FROM app.berichte
          WHERE id = $1 AND geloescht_am IS NULL`,
        [id],
      );

      const vorhanden = rows[0];

      if (!vorhanden) {
        throw new HttpError(404, 'Bericht nicht gefunden');
      }

      if (benutzer.rolle !== 'admin' && vorhanden.erstellt_von !== benutzer.id) {
        throw new HttpError(403, 'Kein Zugriff auf diesen Bericht');
      }

      await db.query(
        `UPDATE app.berichte
            SET geloescht_am = now(),
                revision = revision + 1,
                aktualisiert_am = now()
          WHERE id = $1`,
        [id],
      );

      res.status(204).end();
    }),
  );

  return router;
}
