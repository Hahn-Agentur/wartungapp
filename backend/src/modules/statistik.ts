import { Router, type RequestHandler } from 'express';

import type { Database } from '../db/pool.js';
import { asyncHandler } from '../lib/http.js';

interface StatistikZeile {
  kunden_gesamt: string;
  anlagen_gesamt: string;
  anlagen_mit_stoerungen: string;
  techniker_gesamt: string;
  komponenten_gesamt: string;
}

/**
 * Unternehmens-Kennzahlen für die Dashboard-Infotafel.
 *
 * Nur lesend, für alle angemeldeten Benutzer verfügbar.
 */
export function erzeugeStatistikRouter(
  db: Database,
  auth: RequestHandler,
): Router {
  const router = Router();
  router.use('/api', auth);

  router.get(
    '/api/statistik',
    asyncHandler(async (_req, res) => {
      const { rows } = await db.query<StatistikZeile>(
        `SELECT
           (SELECT count(*) FROM app.kunden
             WHERE geloescht_am IS NULL) AS kunden_gesamt,
           (SELECT count(*) FROM app.anlagen
             WHERE geloescht_am IS NULL) AS anlagen_gesamt,
           (SELECT count(*)
              FROM app.anlagen a
             WHERE a.geloescht_am IS NULL
               AND EXISTS (
                 SELECT 1 FROM app.komponenten k
                  WHERE k.anlagen_id = a.id
                    AND k.geloescht_am IS NULL
                    AND k.status = 'nichtInOrdnung'
               )) AS anlagen_mit_stoerungen,
           (SELECT count(*) FROM app.benutzer
             WHERE rolle = 'techniker') AS techniker_gesamt,
           (SELECT count(*) FROM app.komponenten
             WHERE geloescht_am IS NULL) AS komponenten_gesamt`,
      );

      const zeile = rows[0]!;

      res.json({
        kundenGesamt: Number(zeile.kunden_gesamt),
        anlagenGesamt: Number(zeile.anlagen_gesamt),
        anlagenMitStoerungen: Number(zeile.anlagen_mit_stoerungen),
        technikerGesamt: Number(zeile.techniker_gesamt),
        komponentenGesamt: Number(zeile.komponenten_gesamt),
      });
    }),
  );

  return router;
}