import { Router, type RequestHandler } from 'express';
import { z } from 'zod';

import { aktuellerBenutzer, requireRole } from '../auth/middleware.js';
import type { Database } from '../db/pool.js';
import { protokolliere } from '../lib/changelog.js';
import { asyncHandler, HttpError, validiere } from '../lib/http.js';

const komponentenEingabeSchema = z.object({
  name: z.string().trim().min(1),
  nummer: z.string().max(200).default(''),
  stueckzahl: z.number().int().min(1).default(1),
  beschreibung: z.string().default(''),
  eigenschaften: z.record(z.string(), z.unknown()).default({}),
});

const anlagentypSchema = z.object({
  name: z.string().trim().min(1),
  beschreibung: z.string().default(''),
  vorlageId: z.string().uuid().nullable().optional(),
  komponenten: z.array(komponentenEingabeSchema).default([]),
});

type KomponentenEingabe = z.infer<typeof komponentenEingabeSchema>;

interface AnlagentypZeile {
  id: string;
  name: string;
  beschreibung: string;
  vorlage_id: string | null;
  revision: number;
}

function typZuApi(
  zeile: AnlagentypZeile,
  komponenten: Record<string, unknown>[],
): Record<string, unknown> {
  return {
    id: zeile.id,
    name: zeile.name,
    beschreibung: zeile.beschreibung,
    vorlageId: zeile.vorlage_id,
    revision: zeile.revision,
    komponenten,
  };
}

async function ladeKomponenten(
  client: Database,
  anlagentypId: string,
): Promise<Record<string, unknown>[]> {
  const { rows } = await client.query<Record<string, unknown>>(
    `SELECT id, name, nummer, stueckzahl, beschreibung, eigenschaften,
            reihenfolge
       FROM app.anlagentyp_komponenten
      WHERE anlagentyp_id = $1
      ORDER BY reihenfolge ASC, name ASC`,
    [anlagentypId],
  );

  return rows;
}

async function speichereKomponenten(
  tx: Database,
  anlagentypId: string,
  komponenten: KomponentenEingabe[],
): Promise<void> {
  await tx.query(
    'DELETE FROM app.anlagentyp_komponenten WHERE anlagentyp_id = $1',
    [anlagentypId],
  );

  let index = 0;
  for (const komponente of komponenten) {
    await tx.query(
      `INSERT INTO app.anlagentyp_komponenten
         (anlagentyp_id, name, nummer, stueckzahl, beschreibung,
          eigenschaften, reihenfolge)
       VALUES ($1, $2, $3, $4, $5, $6, $7)`,
      [
        anlagentypId,
        komponente.name,
        komponente.nummer,
        komponente.stueckzahl,
        komponente.beschreibung,
        JSON.stringify(komponente.eigenschaften),
        index++,
      ],
    );
  }
}

/**
 * Anlagentypen-Verwaltung (nur Admin). Komponenten werden als Teil des Typs
 * in einer Transaktion gespeichert.
 */
export function erzeugeAnlagentypenRouter(
  db: Database,
  auth: RequestHandler,
): Router {
  const router = Router();
  router.use('/api', auth);

  router.get(
    '/api/anlagentypen',
    asyncHandler(async (_req, res) => {
      const typen = await db.query<AnlagentypZeile>(
        `SELECT id, name, beschreibung, vorlage_id, revision
           FROM app.anlagentypen
          WHERE geloescht_am IS NULL
          ORDER BY name`,
      );

      const ergebnis: Record<string, unknown>[] = [];
      for (const zeile of typen.rows) {
        ergebnis.push(typZuApi(zeile, await ladeKomponenten(db, zeile.id)));
      }

      res.json(ergebnis);
    }),
  );

  router.post(
    '/api/anlagentypen',
    requireRole('admin'),
    asyncHandler(async (req, res) => {
      const eingabe = validiere(anlagentypSchema, req.body);
      const benutzer = aktuellerBenutzer(res);

      const ergebnis = await db.transaction(async (tx) => {
        const { rows } = await tx.query<AnlagentypZeile>(
          `INSERT INTO app.anlagentypen (name, beschreibung, vorlage_id)
           VALUES ($1, $2, $3)
           RETURNING id, name, beschreibung, vorlage_id, revision`,
          [eingabe.name, eingabe.beschreibung, eingabe.vorlageId ?? null],
        );
        const zeile = rows[0]!;

        await speichereKomponenten(tx, zeile.id, eingabe.komponenten);
        const api = typZuApi(zeile, await ladeKomponenten(tx, zeile.id));

        await protokolliere(tx, {
          entity: 'anlagentyp',
          entityId: zeile.id,
          operation: 'upsert',
          revision: zeile.revision,
          payload: api,
          akteurId: benutzer.id,
        });

        return api;
      });

      res.status(201).json(ergebnis);
    }),
  );

  router.patch(
    '/api/anlagentypen/:id',
    requireRole('admin'),
    asyncHandler(async (req, res) => {
      const id = validiere(z.string().uuid(), req.params.id);
      const eingabe = validiere(anlagentypSchema, req.body);
      const benutzer = aktuellerBenutzer(res);

      const ergebnis = await db.transaction(async (tx) => {
        const { rows } = await tx.query<AnlagentypZeile>(
          `UPDATE app.anlagentypen
              SET name = $1, beschreibung = $2, vorlage_id = $3,
                  revision = revision + 1, aktualisiert_am = now()
            WHERE id = $4 AND geloescht_am IS NULL
            RETURNING id, name, beschreibung, vorlage_id, revision`,
          [eingabe.name, eingabe.beschreibung, eingabe.vorlageId ?? null, id],
        );
        const zeile = rows[0];

        if (!zeile) {
          throw new HttpError(404, 'Anlagentyp nicht gefunden');
        }

        await speichereKomponenten(tx, id, eingabe.komponenten);
        const api = typZuApi(zeile, await ladeKomponenten(tx, id));

        await protokolliere(tx, {
          entity: 'anlagentyp',
          entityId: id,
          operation: 'upsert',
          revision: zeile.revision,
          payload: api,
          akteurId: benutzer.id,
        });

        return api;
      });

      res.json(ergebnis);
    }),
  );

  router.delete(
    '/api/anlagentypen/:id',
    requireRole('admin'),
    asyncHandler(async (req, res) => {
      const id = validiere(z.string().uuid(), req.params.id);

      const ergebnis = await db.query(
        `UPDATE app.anlagentypen
            SET geloescht_am = now(), revision = revision + 1,
                aktualisiert_am = now()
          WHERE id = $1 AND geloescht_am IS NULL
          RETURNING id`,
        [id],
      );

      if (!ergebnis.rows[0]) {
        throw new HttpError(404, 'Anlagentyp nicht gefunden');
      }

      res.status(204).end();
    }),
  );

  return router;
}
