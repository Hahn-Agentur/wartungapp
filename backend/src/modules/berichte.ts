import { Router, type RequestHandler } from 'express';
import { z } from 'zod';

import { aktuellerBenutzer } from '../auth/middleware.js';
import type { Database } from '../db/pool.js';
import { asyncHandler, HttpError, validiere } from '../lib/http.js';

const berichtSchema = z.object({
  kundeName: z.string().trim().min(1),
  bereichName: z.string().trim().min(1),
  kundeNummer: z.string().default(''),
  zeitraumVon: z.coerce.date().nullable().optional(),
  zeitraumBis: z.coerce.date().nullable().optional(),
  erstelltAm: z.coerce.date().optional(),
  daten: z.record(z.string(), z.unknown()).default({}),
});

function berichtZuApi(zeile: Record<string, unknown>): Record<string, unknown> {
  return {
    id: zeile.id,
    kundeName: zeile.kunde_name,
    bereichName: zeile.bereich_name,
    kundeNummer: zeile.kunde_nummer,
    zeitraumVon: zeile.zeitraum_von,
    zeitraumBis: zeile.zeitraum_bis,
    erstelltAm: zeile.erstellt_am,
    daten: zeile.daten,
    erstelltVon: zeile.erstellt_von,
    revision: zeile.revision,
  };
}

/**
 * Wartungsberichte.
 *
 * Berichte werden vollständig auf dem Client erzeugt und als Snapshot
 * (`daten`) abgelegt. Admin sieht/löscht alle Berichte; Techniker nur die von
 * ihm erstellten.
 */
export function erzeugeBerichteRouter(
  db: Database,
  auth: RequestHandler,
): Router {
  const router = Router();
  router.use('/api', auth);

  router.get(
    '/api/berichte',
    asyncHandler(async (_req, res) => {
      const benutzer = aktuellerBenutzer(res);
      const bedingungen = ['geloescht_am IS NULL'];
      const werte: unknown[] = [];

      if (benutzer.rolle !== 'admin') {
        bedingungen.push('erstellt_von = $1');
        werte.push(benutzer.id);
      }

      const { rows } = await db.query<Record<string, unknown>>(
        `SELECT * FROM app.berichte
          WHERE ${bedingungen.join(' AND ')}
          ORDER BY erstellt_am DESC`,
        werte,
      );

      res.json(rows.map(berichtZuApi));
    }),
  );

  router.post(
    '/api/berichte',
    asyncHandler(async (req, res) => {
      const benutzer = aktuellerBenutzer(res);
      const eingabe = validiere(berichtSchema, req.body);

      const { rows } = await db.query<Record<string, unknown>>(
        `INSERT INTO app.berichte
           (kunde_name, bereich_name, kunde_nummer, zeitraum_von, zeitraum_bis,
            erstellt_am, daten, erstellt_von)
         VALUES ($1, $2, $3, $4, $5, COALESCE($6, now()), $7, $8)
         RETURNING *`,
        [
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
      const id = validiere(z.string().uuid(), req.params.id);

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
