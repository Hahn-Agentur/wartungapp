import request from 'supertest';
import { describe, expect, it, vi } from 'vitest';

import type { Database } from '../src/db/pool.js';
import { createApp } from '../src/http/app.js';

function datenbank(): Database {
  const db: Database = {
    query: vi.fn(async () => ({ rows: [], rowCount: 1 })),
    transaction: async (arbeit) => arbeit(db),
  };

  return db;
}

describe('CORS', () => {
  it('setzt ohne erlaubte Origins keine CORS-Header', async () => {
    const app = createApp({ db: datenbank(), corsOrigins: [] });

    const antwort = await request(app)
      .get('/health')
      .set('Origin', 'https://fremd.example.com');

    expect(antwort.headers['access-control-allow-origin']).toBeUndefined();
  });

  it('erlaubt genau die konfigurierten Origins', async () => {
    const app = createApp({
      db: datenbank(),
      corsOrigins: ['https://app.example.com'],
    });

    const erlaubt = await request(app)
      .get('/health')
      .set('Origin', 'https://app.example.com');

    expect(erlaubt.headers['access-control-allow-origin']).toBe(
      'https://app.example.com',
    );

    const fremd = await request(app)
      .get('/health')
      .set('Origin', 'https://fremd.example.com');

    expect(fremd.headers['access-control-allow-origin']).toBeUndefined();
  });
});
