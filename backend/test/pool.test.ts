import { describe, expect, it } from 'vitest';

import { createPool } from '../src/db/pool.js';

describe('createPool', () => {
  it('setzt Timeouts und reicht Serverseitige Optionen durch', async () => {
    const pool = createPool('postgres://u:p@localhost:5432/db', {
      max: 5,
      connectionTimeoutMillis: 1000,
      idleTimeoutMillis: 2000,
      statementTimeoutMillis: 15_000,
      idleInTransactionTimeoutMillis: 15_000,
    });

    expect(pool.options.max).toBe(5);
    expect(pool.options.connectionTimeoutMillis).toBe(1000);
    expect(pool.options.idleTimeoutMillis).toBe(2000);
    expect(pool.options.application_name).toBe('wartungs-api');
    expect(pool.options.options).toBe(
      '-c statement_timeout=15000 -c idle_in_transaction_session_timeout=15000',
    );

    await pool.end();
  });

  it('lässt Server-Optionen weg, wenn keine Timeouts gesetzt sind', async () => {
    const pool = createPool('postgres://u:p@localhost:5432/db');

    expect(pool.options.options).toBeUndefined();

    await pool.end();
  });
});
