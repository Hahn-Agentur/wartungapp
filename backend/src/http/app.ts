import cors from 'cors';
import express from 'express';
import helmet from 'helmet';

import { erzeugeAuthMiddleware } from '../auth/middleware.js';
import type { Database } from '../db/pool.js';
import { errorHandler, notFound } from './middleware.js';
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
}

export function createApp({ db }: AppOptions): express.Express {
  const app = express();

  app.disable('x-powered-by');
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

  const auth = erzeugeAuthMiddleware(db);
  app.use(erzeugeAuthRouter(db, auth));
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
