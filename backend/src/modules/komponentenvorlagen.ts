import { Router, type RequestHandler } from 'express';
import { z } from 'zod';

import { aktuellerBenutzer, requireRole } from '../auth/middleware.js';
import type { Database } from '../db/pool.js';
import { protokolliere } from '../lib/changelog.js';
import { asyncHandler, HttpError, validiere } from '../lib/http.js';

const feldSchema = z.object({
  name: z.string().trim().min(1),
  typ: z.enum(['text', 'zahl', 'auswahl']).default('text'),
  optionen: z.array(z.string()).default([]),
  muster: z.string().default(''),
});

const vorlageSchema = z.object({
  name: z.string().trim().min(1),
  beschreibung: z.string().default(''),
  felder: z.array(feldSchema).default([]),
});

type FeldEingabe = z.infer<typeof feldSchema>;

interface VorlageZeile {
  id: string;
  name: string;
  beschreibung: string;
  revision: number;
}

function feldZuApi(zeile: Record<string, unknown>): Record<string, unknown> {
  return {
    id: zeile.id,
    name: zeile.name,
    typ: zeile.typ,
    optionen: zeile.optionen ?? [],
    muster: zeile.muster,
  };
}

function vorlageZuApi(
  zeile: VorlageZeile,
  felder: Record<string, unknown>[],
): Record<string, unknown> {
  return {
    id: zeile.id,
    name: zeile.name,
    beschreibung: zeile.beschreibung,
    revision: zeile.revision,
    felder: felder.map(feldZuApi),
  };
}

async function ladeFelder(
  client: Database,
  vorlageId: string,
): Promise<Record<string, unknown>[]> {
  const { rows } = await client.query<Record<string, unknown>>(
    `SELECT id, name, typ, optionen, muster
       FROM app.komponenten_vorlage_felder
      WHERE vorlage_id = $1
      ORDER BY reihenfolge ASC, name ASC`,
    [vorlageId],
  );

  return rows;
}

async function speichereFelder(
  tx: Database,
  vorlageId: string,
  felder: FeldEingabe[],
): Promise<void> {
  await tx.query(
    'DELETE FROM app.komponenten_vorlage_felder WHERE vorlage_id = $1',
    [vorlageId],
  );

  let index = 0;
  for (const feld of felder) {
    await tx.query(
      `INSERT INTO app.komponenten_vorlage_felder
         (vorlage_id, name, typ, optionen, muster, reihenfolge)
       VALUES ($1, $2, $3, $4::jsonb, $5, $6)`,
      [
        vorlageId,
        feld.name,
        feld.typ,
        JSON.stringify(feld.optionen),
        feld.muster,
        index++,
      ],
    );
  }
}

/**
 * Komponentenvorlagen-Verwaltung (nur Admin). Felder werden als Teil der
 * Vorlage in einer Transaktion gespeichert.
 */
export function erzeugeKomponentenvorlagenRouter(
  db: Database,
  auth: RequestHandler,
): Router {
  const router = Router();
  router.use('/api', auth);

  router.get(
    '/api/komponentenvorlagen',
    asyncHandler(async (_req, res) => {
      const vorlagen = await db.query<VorlageZeile>(
        `SELECT id, name, beschreibung, revision
           FROM app.komponenten_vorlagen
          WHERE geloescht_am IS NULL
          ORDER BY name`,
      );

      const ergebnis: Record<string, unknown>[] = [];
      for (const zeile of vorlagen.rows) {
        ergebnis.push(vorlageZuApi(zeile, await ladeFelder(db, zeile.id)));
      }

      res.json(ergebnis);
    }),
  );

  router.post(
    '/api/komponentenvorlagen',
    requireRole('admin'),
    asyncHandler(async (req, res) => {
      const eingabe = validiere(vorlageSchema, req.body);
      const benutzer = aktuellerBenutzer(res);

      const ergebnis = await db.transaction(async (tx) => {
        const { rows } = await tx.query<VorlageZeile>(
          `INSERT INTO app.komponenten_vorlagen (name, beschreibung)
           VALUES ($1, $2)
           RETURNING id, name, beschreibung, revision`,
          [eingabe.name, eingabe.beschreibung],
        );
        const zeile = rows[0]!;

        await speichereFelder(tx, zeile.id, eingabe.felder);
        const api = vorlageZuApi(zeile, await ladeFelder(tx, zeile.id));

        await protokolliere(tx, {
          entity: 'komponentenvorlage',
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
    '/api/komponentenvorlagen/:id',
    requireRole('admin'),
    asyncHandler(async (req, res) => {
      const id = validiere(z.string().uuid(), req.params.id);
      const eingabe = validiere(vorlageSchema, req.body);
      const benutzer = aktuellerBenutzer(res);

      const ergebnis = await db.transaction(async (tx) => {
        const { rows } = await tx.query<VorlageZeile>(
          `UPDATE app.komponenten_vorlagen
              SET name = $1, beschreibung = $2,
                  revision = revision + 1, aktualisiert_am = now()
            WHERE id = $3 AND geloescht_am IS NULL
            RETURNING id, name, beschreibung, revision`,
          [eingabe.name, eingabe.beschreibung, id],
        );
        const zeile = rows[0];

        if (!zeile) {
          throw new HttpError(404, 'Komponentenvorlage nicht gefunden');
        }

        await speichereFelder(tx, id, eingabe.felder);
        const api = vorlageZuApi(zeile, await ladeFelder(tx, id));

        await protokolliere(tx, {
          entity: 'komponentenvorlage',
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
    '/api/komponentenvorlagen/:id',
    requireRole('admin'),
    asyncHandler(async (req, res) => {
      const id = validiere(z.string().uuid(), req.params.id);

      const ergebnis = await db.query(
        `UPDATE app.komponenten_vorlagen
            SET geloescht_am = now(), revision = revision + 1,
                aktualisiert_am = now()
          WHERE id = $1 AND geloescht_am IS NULL
          RETURNING id`,
        [id],
      );

      if (!ergebnis.rows[0]) {
        throw new HttpError(404, 'Komponentenvorlage nicht gefunden');
      }

      res.status(204).end();
    }),
  );

  return router;
}
