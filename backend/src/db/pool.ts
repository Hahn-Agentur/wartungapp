import pg from 'pg';

const { Pool } = pg;

export interface QueryResult<Row> {
  rows: Row[];
  rowCount: number;
}

export interface Database {
  query<Row = Record<string, unknown>>(
    text: string,
    values?: unknown[],
  ): Promise<QueryResult<Row>>;

  transaction<T>(arbeit: (tx: Database) => Promise<T>): Promise<T>;
}

export interface PoolOptions {
  max?: number;
  ssl?: boolean;
}

export function createPool(
  connectionString: string,
  options: PoolOptions = {},
): pg.Pool {
  return new Pool({
    connectionString,
    max: options.max ?? 10,
    ssl: options.ssl ? { rejectUnauthorized: false } : undefined,
  });
}

function clientDatenbank(client: pg.PoolClient): Database {
  return {
    async query<Row>(text: string, values?: unknown[]) {
      const ergebnis = await client.query(text, values);
      return {
        rows: ergebnis.rows as Row[],
        rowCount: ergebnis.rowCount ?? 0,
      };
    },
    transaction: () => {
      throw new Error('Verschachtelte Transaktionen werden nicht unterstützt.');
    },
  };
}

export function createDatabase(pool: pg.Pool): Database {
  return {
    async query<Row>(text: string, values?: unknown[]) {
      const ergebnis = await pool.query(text, values);
      return {
        rows: ergebnis.rows as Row[],
        rowCount: ergebnis.rowCount ?? 0,
      };
    },

    async transaction<T>(arbeit: (tx: Database) => Promise<T>): Promise<T> {
      const client = await pool.connect();

      try {
        await client.query('BEGIN');
        const ergebnis = await arbeit(clientDatenbank(client));
        await client.query('COMMIT');
        return ergebnis;
      } catch (fehler) {
        await client.query('ROLLBACK');
        throw fehler;
      } finally {
        client.release();
      }
    },
  };
}
