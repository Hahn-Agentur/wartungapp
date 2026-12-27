import cors from 'cors';
import express from 'express';
import helmet from 'helmet';

import { erzeugeAuthMiddleware } from '../auth/middleware.js';
import { corsOriginsAusEnv } from '../config/env.js';
import type { Database } from '../db/pool.js';
import { errorHandler, notFound } from './middleware.js';
import { PostgresRateLimitStore } from './rate-limit-store.js';
import { requestProtokoll } from './request-log.js';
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
  /**
   * Erlaubte CORS-Origins. Ohne Angabe aus der Umgebung (`CORS_ORIGINS`);
   * eine leere Liste deaktiviert CORS komplett.
   */
  corsOrigins?: string[];
}

export function createApp({
  db,
  rateLimit,
  corsOrigins,
}: AppOptions): express.Express {
  const app = express();
  const limitKonfiguration =
    rateLimit === undefined ? rateLimitAusEnv() : rateLimit;
  const erlaubteOrigins = corsOrigins ?? corsOriginsAusEnv();

  app.disable('x-powered-by');
  // Läuft hinter Firebase Hosting/Cloud Run (ein Proxy-Hop) – nötig, damit
  // `req.ip` und damit das Rate-Limiting die echte Client-IP sieht.
  app.set('trust proxy', 1);
  // Request-ID vergeben/übernehmen und jede Anfrage strukturiert protokollieren.
  app.use(requestProtokoll);
  app.use(helmet());
  // Nur konfigurierte Origins erlauben; ohne Konfiguration keine CORS-Header
  // (die native App und der Firebase-Proxy sind same-origin).
  app.use(
    erlaubteOrigins.length > 0
      ? cors({ origin: erlaubteOrigins })
      : cors({ origin: false }),
  );
  app.use(express.json({ limit: '2mb' }));

  // Liveness: nur der Prozess, ohne DB-Zugriff – für Cloud-Run-Probes.
  app.get('/livez', (_req, res) => {
    res.json({ status: 'ok' });
  });

  app.get('/health', async (_req, res) => {
    try {
      await db.query('SELECT 1');
      res.json({ status: 'ok', database: 'up' });
    } catch {
      res.status(503).json({ status: 'degraded', database: 'down' });
    }
  });

  // Geteilter Postgres-Store (nur bei `RATE_LIMIT_STORE=postgres`), damit das
  // Limit über alle Cloud-Run-Instanzen hinweg gilt. Jeder Limiter bekommt ein
  // eigenes Präfix, damit sich die Zähler nicht überschreiben.
  const storeFuer = (
    prefix: string,
    windowSeconds: number,
  ): PostgresRateLimitStore | undefined =>
    limitKonfiguration !== false && limitKonfiguration.store === 'postgres'
      ? new PostgresRateLimitStore(db, prefix, windowSeconds)
      : undefined;

  const globalerLimiter =
    limitKonfiguration === false
      ? null
      : erstelleGlobalenLimiter(
          limitKonfiguration,
          storeFuer('global', limitKonfiguration.globalWindowSeconds),
        );
  const authLimiter =
    limitKonfiguration === false
      ? null
      : erstelleAuthLimiter(
          limitKonfiguration,
          storeFuer('auth', limitKonfiguration.authWindowSeconds),
        );
  const refreshLimiter =
    limitKonfiguration === false
      ? null
      : erstelleRefreshLimiter(
          limitKonfiguration,
          storeFuer('refresh', limitKonfiguration.refreshWindowSeconds),
        );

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
