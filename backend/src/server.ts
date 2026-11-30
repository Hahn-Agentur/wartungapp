import { env } from './config/env.js';
import { createDatabase, createPool } from './db/pool.js';
import { createApp } from './http/app.js';

const pool = createPool(env.DATABASE_URL, {
  max: env.DB_POOL_MAX,
  ssl: env.DATABASE_SSL,
});
const app = createApp({ db: createDatabase(pool) });

const server = app.listen(env.PORT, () => {
  console.log(`Wartungs-API läuft auf Port ${env.PORT} (${env.NODE_ENV})`);
});

async function herunterfahren(signal: string): Promise<void> {
  console.log(`${signal} empfangen, fahre herunter ...`);
  server.close();
  await pool.end();
  process.exit(0);
}

process.on('SIGINT', () => void herunterfahren('SIGINT'));
process.on('SIGTERM', () => void herunterfahren('SIGTERM'));
