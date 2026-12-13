import { Router, type RequestHandler } from 'express';
import { z } from 'zod';

import { aktuellerBenutzer } from '../auth/middleware.js';
import type { Database } from '../db/pool.js';
import { asyncHandler, HttpError, validiere } from '../lib/http.js';
import { historieZuApi, statusWechselInTransaktion } from './maintenance.js';
import {
  ressourcen,
  ressourceFuer,
  wendeOperationAn,
  zuApi,
} from './master-data.js';
import type { KomponentenStatus } from './maintenance.js';

const entitySchema = z.enum([
  'kunde',
  'bereich',
  'anlage',
  'komponente',
  'anlagenplan',
  'plan_element',
  'plan_symbol',
  'status',
]);

const operationSchema = z.object({
  clientOpId: z.string().min(1),
  entity: entitySchema,
  entityId: z.string().uuid().optional(),
  operation: z.enum(['create', 'update', 'delete']),
  baseRevision: z.number().int().positive().optional(),
  payload: z.record(z.string(), z.unknown()).default({}),
  clientTimestamp: z.coerce.date().optional(),
});

const pushSchema = z.object({
  deviceId: z.string().min(1),
  operationen: z.array(operationSchema).min(1).max(200),
});

const statusPayloadSchema = z.object({
  neuerStatus: z.enum(['inOrdnung', 'inBeobachtung', 'nichtInOrdnung']),
  bemerkung: z.string().max(2000).default(''),
  ereignetAm: z.coerce.date().optional(),
  elementId: z.string().uuid().nullable().optional(),
  wartungId: z.string().uuid().nullable().optional(),
});

interface AenderungsZeile {
  seq: string | number;
  entity: string;
  entity_id: string;
  operation: string;
  revision: number;
  payload: unknown;
  geaendert_am: Date;
  akteur_id: string | null;
}

function aenderungZuApi(zeile: AenderungsZeile): Record<string, unknown> {
  return {
    seq: Number(zeile.seq),
    entity: zeile.entity,
    entityId: zeile.entity_id,
    operation: zeile.operation,
    revision: zeile.revision,
    payload: zeile.payload,
    geaendertAm: zeile.geaendert_am,
    akteurId: zeile.akteur_id,
  };
}

export function erzeugeSyncRouter(
  db: Database,
  auth: RequestHandler,
): Router {
  const router = Router();
  router.use('/api/sync', auth);

  router.get(
    '/api/sync/snapshot',
    asyncHandler(async (_req, res) => {
      // Cursor VOR den Datenabfragen lesen: So ist garantiert, dass er nicht
      // größer ist als der tatsächlich gelieferte Datenstand. Änderungen, die
      // danach eintreffen, haben eine höhere `seq` und werden vom Delta-Sync
      // (`/api/sync/changes`) nachgeliefert.
      const cursor = await db.query<{ cursor: string | null }>(
        'SELECT max(seq)::text AS cursor FROM app.aenderungslog',
      );

      const daten: Record<string, unknown> = {};
      const schluessel: Record<string, string> = {
        kunde: 'kunden',
        bereich: 'bereiche',
        anlage: 'anlagen',
        komponente: 'komponenten',
        anlagenplan: 'anlagenplaene',
        plan_element: 'planElemente',
        plan_symbol: 'planSymbole',
        wartung: 'wartungen',
      };

      for (const ressource of ressourcen) {
        const { rows } = await db.query<Record<string, unknown>>(
          `SELECT * FROM ${ressource.tabelle}
            WHERE geloescht_am IS NULL
            ORDER BY ${ressource.sortierung}`,
        );
        daten[schluessel[ressource.entity]!] = rows.map((zeile) =>
          zuApi(zeile, ressource),
        );
      }

      const historie = await db.query<Parameters<typeof historieZuApi>[0]>(
        `SELECT h.*, b.name AS techniker_name
           FROM app.wartungshistorie h
           JOIN app.benutzer b ON b.id = h.techniker_id
          ORDER BY h.ereignet_am ASC
          LIMIT 5000`,
      );
      daten.wartungshistorie = historie.rows.map(historieZuApi);

      const fotos = await db.query<Record<string, unknown>>(
        `SELECT * FROM app.fotos ORDER BY aufgenommen_am ASC LIMIT 5000`,
      );
      daten.fotos = fotos.rows.map((zeile) => ({
        id: zeile.id,
        komponenteId: zeile.komponente_id,
        historieId: zeile.historie_id,
        anlageId: zeile.anlage_id,
        mimeTyp: zeile.mime_typ,
        beschreibung: zeile.beschreibung,
        aufgenommenAm: zeile.aufgenommen_am,
        technikerId: zeile.techniker_id,
        erstelltAm: zeile.erstellt_am,
        clientFotoId: zeile.client_foto_id,
        dateiUrl: `/api/fotos/${zeile.id as string}/datei`,
      }));

      res.json({
        cursor: Number(cursor.rows[0]?.cursor ?? 0),
        ...daten,
      });
    }),
  );

  router.get(
    '/api/sync/changes',
    asyncHandler(async (req, res) => {
      const since = Math.max(
        Number.parseInt(String(req.query.since ?? '0'), 10) || 0,
        0,
      );
      const limit = Math.min(
        Number.parseInt(String(req.query.limit ?? '200'), 10) || 200,
        1000,
      );

      const { rows } = await db.query<AenderungsZeile>(
        `SELECT seq, entity, entity_id, operation, revision, payload,
                geaendert_am, akteur_id
           FROM app.aenderungslog
          WHERE seq > $1
          ORDER BY seq
          LIMIT $2`,
        [since, limit],
      );

      res.json({
        changes: rows.map(aenderungZuApi),
        nextCursor:
          rows.length > 0 ? Number(rows[rows.length - 1]!.seq) : since,
        hasMore: rows.length === limit,
      });
    }),
  );

  router.post(
    '/api/sync/push',
    asyncHandler(async (req, res) => {
      const eingabe = validiere(pushSchema, req.body);
      const benutzer = aktuellerBenutzer(res);
      const ergebnisse: Array<Record<string, unknown>> = [];

      for (const operation of eingabe.operationen) {
        const bereitsVerarbeitet = await db.query<{ ergebnis: unknown }>(
          'SELECT ergebnis FROM app.verarbeitete_operationen WHERE client_op_id = $1',
          [operation.clientOpId],
        );

        if (bereitsVerarbeitet.rows[0]) {
          ergebnisse.push({
            clientOpId: operation.clientOpId,
            ...(bereitsVerarbeitet.rows[0].ergebnis as Record<string, unknown>),
          });
          continue;
        }

        if (benutzer.rolle === 'techniker') {
          let erlaubt = operation.entity === 'status';

          if (operation.entity === 'komponente') {
            if (operation.operation !== 'delete') {
              erlaubt = true;
            } else if (operation.entityId) {
              const ressource = ressourceFuer('komponente');
              erlaubt = ressource.darfLoeschen
                ? await ressource.darfLoeschen(
                    db,
                    operation.entityId,
                    benutzer,
                  )
                : false;
            }
          }

          if (!erlaubt) {
            ergebnisse.push({
              clientOpId: operation.clientOpId,
              status: 'rejected',
              error: 'Fehlende Berechtigung für diese Synchronisation',
            });
            continue;
          }
        }

        try {
          const ergebnis = await db.transaction(async (tx) => {
            let result: Record<string, unknown>;

            if (operation.entity === 'status') {
              if (!operation.entityId) {
                throw new HttpError(400, 'entityId fehlt für Statuswechsel');
              }

              const payload = validiere(
                statusPayloadSchema,
                operation.payload,
              );
              const statusErgebnis = await statusWechselInTransaktion(
                tx,
                benutzer,
                {
                  komponenteId: operation.entityId,
                  neuerStatus: payload.neuerStatus as KomponentenStatus,
                  bemerkung: payload.bemerkung,
                  ereignetAm:
                    payload.ereignetAm ??
                    operation.clientTimestamp ??
                    new Date(),
                  elementId: payload.elementId,
                  clientEreignisId: operation.clientOpId,
                  wartungId: payload.wartungId,
                },
              );

              result = {
                status: 'applied',
                serverRevision:
                  (statusErgebnis.komponente.revision as number) ?? 1,
                serverPayload: statusErgebnis,
              };
            } else {
              const ressource = ressourceFuer(operation.entity);
              const opErgebnis = await wendeOperationAn(
                tx,
                ressource,
                operation.operation,
                {
                  id: operation.entityId,
                  payload: operation.payload,
                  baseRevision: operation.baseRevision,
                },
                benutzer.id,
              );

              result =
                opErgebnis.status === 'conflict'
                  ? {
                      status: 'conflict',
                      serverRevision: opErgebnis.serverRevision,
                      serverPayload: opErgebnis.serverPayload,
                    }
                  : {
                      status: 'applied',
                      serverRevision: opErgebnis.serverRevision,
                      serverPayload: opErgebnis.serverPayload,
                    };
            }

            await tx.query(
              `INSERT INTO app.verarbeitete_operationen
                 (client_op_id, benutzer_id, ergebnis)
               VALUES ($1, $2, $3)`,
              [operation.clientOpId, benutzer.id, result],
            );

            return result;
          });

          ergebnisse.push({
            clientOpId: operation.clientOpId,
            ...ergebnis,
          });
        } catch (fehler) {
          ergebnisse.push({
            clientOpId: operation.clientOpId,
            status: 'rejected',
            error:
              fehler instanceof Error
                ? fehler.message
                : 'Unbekannter Fehler',
          });
        }
      }

      res.json({ ergebnisse });
    }),
  );

  return router;
}
