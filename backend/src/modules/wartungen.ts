import { Router, type RequestHandler } from 'express';
import { z } from 'zod';

import { aktuellerBenutzer } from '../auth/middleware.js';
import type { Database } from '../db/pool.js';
import { protokolliere } from '../lib/changelog.js';
import { asyncHandler, HttpError, validiere } from '../lib/http.js';
import { ressourceFuer, zuApi } from './master-data.js';

const statusEingabeSchema = z.object({
  status: z.enum(['inArbeit', 'abgeschlossen']),
});

/**
 * Wartungsplaner: Statusübergänge einer Wartung.
 *
 * Anlegen/Bearbeiten/Löschen läuft über die generische Stammdaten-Ressource
 * `wartungen` (nur Admin). Den Status (starten/abschließen) darf zusätzlich
 * der zugewiesene Techniker setzen.
 */
export function erzeugeWartungenRouter(
  db: Database,
  auth: RequestHandler,
): Router {
  const router = Router();
  router.use('/api', auth);

  router.post(
    '/api/wartungen/:id/status',
    asyncHandler(async (req, res) => {
      const id = validiere(z.string().uuid(), req.params.id);
      const eingabe = validiere(statusEingabeSchema, req.body);
      const benutzer = aktuellerBenutzer(res);

      const ergebnis = await db.transaction(async (tx) => {
        const wartung = await tx.query<{
          techniker_id: string;
          bereich_id: string;
          revision: number;
        }>(
          `SELECT techniker_id, bereich_id, revision
             FROM app.wartungen
            WHERE id = $1 AND geloescht_am IS NULL
            FOR UPDATE`,
          [id],
        );

        const zeile = wartung.rows[0];

        if (!zeile) {
          throw new HttpError(404, 'Wartung nicht gefunden');
        }

        if (benutzer.rolle !== 'admin' && zeile.techniker_id !== benutzer.id) {
          throw new HttpError(
            403,
            'Wartung ist einem anderen Techniker zugewiesen',
          );
        }

        if (eingabe.status === 'abgeschlossen') {
          const zaehlung = await tx.query<{
            gesamt: string;
            geprueft: string;
          }>(
            `SELECT
               (SELECT count(*)
                  FROM app.komponenten k
                  JOIN app.anlagen a ON a.id = k.anlagen_id
                 WHERE a.bereiche_id = $1
                   AND k.geloescht_am IS NULL
                   AND a.geloescht_am IS NULL) AS gesamt,
               (SELECT count(DISTINCT h.komponente_id)
                  FROM app.wartungshistorie h
                  JOIN app.komponenten k ON k.id = h.komponente_id
                  JOIN app.anlagen a ON a.id = k.anlagen_id
                 WHERE h.wartung_id = $2
                   AND a.bereiche_id = $1
                   AND k.geloescht_am IS NULL
                   AND a.geloescht_am IS NULL) AS geprueft`,
            [zeile.bereich_id, id],
          );

          const gesamt = Number(zaehlung.rows[0]?.gesamt ?? 0);
          const geprueft = Number(zaehlung.rows[0]?.geprueft ?? 0);

          if (geprueft < gesamt) {
            throw new HttpError(
              400,
              'Es sind noch nicht alle Komponenten geprüft '
                + `(${geprueft}/${gesamt}).`,
            );
          }
        }

        const aktualisiert = await tx.query<Record<string, unknown>>(
          `UPDATE app.wartungen
              SET status = $1,
                  abgeschlossen_am = CASE
                    WHEN $1 = 'abgeschlossen' THEN now()
                    ELSE NULL
                  END,
                  revision = revision + 1,
                  aktualisiert_am = now()
            WHERE id = $2
            RETURNING *`,
          [eingabe.status, id],
        );

        const geaenderte = aktualisiert.rows[0]!;
        const api = zuApi(geaenderte, ressourceFuer('wartung'));

        await protokolliere(tx, {
          entity: 'wartung',
          entityId: id,
          operation: 'upsert',
          revision: geaenderte.revision as number,
          payload: api,
          akteurId: benutzer.id,
        });

        return api;
      });

      res.json(ergebnis);
    }),
  );

  return router;
}
