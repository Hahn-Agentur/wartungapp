import request from 'supertest';
import { describe, expect, it, vi } from 'vitest';

import type { Database } from '../src/db/pool.js';
import { createApp } from '../src/http/app.js';

function datenbankMit(erreichbar: boolean): Database {
  const datenbank: Database = {
    query: vi.fn(async () => {
      if (!erreichbar) throw new Error('Datenbank nicht erreichbar');
      return { rows: [], rowCount: 1 };
    }),
    transaction: async (arbeit) => arbeit(datenbank),
  };

  return datenbank;
}

describe('GET /health', () => {
  it('meldet ok, wenn die Datenbank erreichbar ist', async () => {
    const app = createApp({ db: datenbankMit(true) });
    const antwort = await request(app).get('/health');

    expect(antwort.status).toBe(200);
    expect(antwort.body).toEqual({ status: 'ok', database: 'up' });
  });

  it('meldet 503, wenn die Datenbank nicht erreichbar ist', async () => {
    const app = createApp({ db: datenbankMit(false) });
    const antwort = await request(app).get('/health');

    expect(antwort.status).toBe(503);
    expect(antwort.body).toEqual({ status: 'degraded', database: 'down' });
  });
});

describe('Fehlerbehandlung', () => {
  it('liefert 404 als JSON für unbekannte Routen', async () => {
    const app = createApp({ db: datenbankMit(true) });
    const antwort = await request(app).get('/gibt-es-nicht');

    expect(antwort.status).toBe(404);
    expect(antwort.body).toMatchObject({ error: 'Not Found' });
  });
});
