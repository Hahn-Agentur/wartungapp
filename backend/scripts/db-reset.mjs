import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const backendDir = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  '..',
);
const datenVerzeichnis = path.join(backendDir, '.pgdata');

await fs.rm(datenVerzeichnis, { recursive: true, force: true });
console.log('Lokale Dev-Datenbank entfernt. Neu starten mit: npm run db:start');
