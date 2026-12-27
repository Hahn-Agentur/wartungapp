import { env } from './config/env.js';
import { createDatabase, createPool } from './db/pool.js';
import { createApp } from './http/app.js';

const pool = createPool(env.DATABASE_URL, {
  max: env.DB_POOL_MAX,
  ssl: env.DATABASE_SSL,
  connectionTimeoutMillis: env.DB_CONNECT_TIMEOUT_MS,
  idleTimeoutMillis: env.DB_IDLE_TIMEOUT_MS,
  statementTimeoutMillis: env.DB_STATEMENT_TIMEOUT_MS,
  idleInTransactionTimeoutMillis: env.DB_IDLE_TX_TIMEOUT_MS,
});
const app = createApp({ db: createDatabase(pool) });

// Cloud Run (und Container allgemein) erwarten, dass auf allen Interfaces
// gelauscht wird; der Port kommt flexibel aus process.env.PORT.
const server = app.listen(env.PORT, '0.0.0.0', () => {
  console.log(`Wartungs-API läuft auf Port ${env.PORT} (${env.NODE_ENV})`);
});

async function herunterfahren(signal: string): Promise<void> {
  console.log(`${signal} empfangen, fahre herunter ...`);

  // Laufende Anfragen zu Ende bedienen, dann den DB-Pool schließen.
  await new Promise<void>((fertig) => server.close(() => fertig()));
  await pool.end();
  process.exit(0);
}

process.on('SIGINT', () => void herunterfahren('SIGINT'));
process.on('SIGTERM', () => void herunterfahren('SIGTERM'));
