import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import EmbeddedPostgres from 'embedded-postgres';

const backendDir = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  '..',
);
const datenVerzeichnis = path.join(backendDir, '.pgdata');

const pg = new EmbeddedPostgres({
  databaseDir: datenVerzeichnis,
  user: 'wartung',
  password: 'wartung',
  port: 5432,
  persistent: true,
  autoRehydrateSymlinks: true,
});

// Nur ein noch nicht initialisiertes Datenverzeichnis vorbereiten.
if (!fs.existsSync(path.join(datenVerzeichnis, 'PG_VERSION'))) {
  await pg.initialise();
}

await pg.start();

const pruefClient = pg.getPgClient('postgres');
await pruefClient.connect();

try {
  const vorhanden = await pruefClient.query(
    'SELECT 1 FROM pg_database WHERE datname = $1',
    ['wartung'],
  );

  if (vorhanden.rowCount === 0) {
    await pg.createDatabase('wartung');
    console.log('Datenbank "wartung" angelegt.');
  }
} finally {
  await pruefClient.end();
}

console.log('PostgreSQL läuft auf localhost:5432 (Benutzer/DB: wartung).');
console.log('Beenden mit Ctrl+C – die Daten bleiben in backend/.pgdata.');

let beendet = false;

async function beenden() {
  if (beendet) return;
  beendet = true;
  console.log('\nStoppe PostgreSQL ...');
  await pg.stop();
  process.exit(0);
}

process.on('SIGINT', beenden);
process.on('SIGTERM', beenden);

// Prozess offen halten, solange PostgreSQL läuft.
setInterval(() => {}, 60_000);
