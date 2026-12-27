import cors from 'cors';
import express from 'express';
import helmet from 'helmet';

import { erzeugeAuthMiddleware } from '../auth/middleware.js';
import type { Database } from '../db/pool.js';
import { errorHandler, notFound } from './middleware.js';
import {
  erstelleAuthLimiter,
  erstelleGlobalenLimiter,
  erstelleRefreshLimiter,
  rateLimitAusEnv,
  type RateLimitConfig,
} from './rate-limit.js';
import { erzeugeAnlagentypenRouter } from '../modules/anlagentypen.js';
import { erzeugeAuthRouter } from '../modules/auth.js';
import { erzeugeBerichteRouter } from '../modules/berichte.js';
import { erzeugeKomponentenvorlagenRouter } from '../modules/komponentenvorlagen.js';
import { erzeugeMaintenanceRouter } from '../modules/maintenance.js';
import { erzeugeMasterDataRouter } from '../modules/master-data.js';
import { erzeugeStatistikRouter } from '../modules/statistik.js';
import { erzeugeSyncRouter } from '../modules/sync.js';
import { erzeugeWartungenRouter } from '../modules/wartungen.js';

export interface AppOptions {
  db: Database;
  /**
   * Rate-Limiting-Konfiguration. Ohne Angabe greift die Umgebungs-Konfiguration
   * (`rateLimitAusEnv`); `false` deaktiviert die Limitierung (z. B. in Tests).
   */
  rateLimit?: RateLimitConfig | false;
}

export function createApp({ db, rateLimit }: AppOptions): express.Express {
  const app = express();
  const limitKonfiguration =
    rateLimit === undefined ? rateLimitAusEnv() : rateLimit;

  app.disable('x-powered-by');
  // Läuft hinter Firebase Hosting/Cloud Run (ein Proxy-Hop) – nötig, damit
  // `req.ip` und damit das Rate-Limiting die echte Client-IP sieht.
  app.set('trust proxy', 1);
  app.use(helmet());
  app.use(cors());
  app.use(express.json({ limit: '2mb' }));

  app.get('/health', async (_req, res) => {
    try {
      await db.query('SELECT 1');
      res.json({ status: 'ok', database: 'up' });
    } catch {
      res.status(503).json({ status: 'degraded', database: 'down' });
    }
  });

  const globalerLimiter =
    limitKonfiguration === false
      ? null
      : erstelleGlobalenLimiter(limitKonfiguration);
  const authLimiter =
    limitKonfiguration === false
      ? null
      : erstelleAuthLimiter(limitKonfiguration);
  const refreshLimiter =
    limitKonfiguration === false
      ? null
      : erstelleRefreshLimiter(limitKonfiguration);

  // Der Healthcheck bleibt unbegrenzt (Cloud-Run-Probes); danach alle API-Routen.
  if (globalerLimiter) {
    app.use(globalerLimiter);
  }

  const auth = erzeugeAuthMiddleware(db);
  app.use(
    erzeugeAuthRouter(db, auth, {
      login: authLimiter ?? undefined,
      refresh: refreshLimiter ?? undefined,
    }),
  );
  app.use(erzeugeBerichteRouter(db, auth));
  app.use(erzeugeMasterDataRouter(db, auth));
  app.use(erzeugeAnlagentypenRouter(db, auth));
  app.use(erzeugeKomponentenvorlagenRouter(db, auth));
  app.use(erzeugeMaintenanceRouter(db, auth));
  app.use(erzeugeWartungenRouter(db, auth));
  app.use(erzeugeStatistikRouter(db, auth));
  app.use(erzeugeSyncRouter(db, auth));

  app.use(notFound);
  app.use(errorHandler);

  return app;
}
