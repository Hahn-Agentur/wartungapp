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
  /** Maximale Wartezeit auf eine freie Verbindung (ms). */
  connectionTimeoutMillis?: number;
  /** Verbindungen, die so lange ungenutzt sind, werden geschlossen (ms). */
  idleTimeoutMillis?: number;
  /** Serverseitiges Statement-Timeout (ms). */
  statementTimeoutMillis?: number;
  /** Serverseitiges Timeout für Transaktionen im Leerlauf (ms). */
  idleInTransactionTimeoutMillis?: number;
}

export function createPool(
  connectionString: string,
  options: PoolOptions = {},
): pg.Pool {
  // Serverseitige Timeouts als Verbindungs-Optionen durchreichen; sie greifen
  // unabhängig von der Anwendung und verhindern hängende Abfragen/Transaktionen.
  const serverOptionen: string[] = [];
  if (options.statementTimeoutMillis !== undefined) {
    serverOptionen.push(`-c statement_timeout=${options.statementTimeoutMillis}`);
  }
  if (options.idleInTransactionTimeoutMillis !== undefined) {
    serverOptionen.push(
      `-c idle_in_transaction_session_timeout=${options.idleInTransactionTimeoutMillis}`,
    );
  }

  return new Pool({
    connectionString,
    max: options.max ?? 10,
    ssl: options.ssl ? { rejectUnauthorized: false } : undefined,
    connectionTimeoutMillis: options.connectionTimeoutMillis,
    idleTimeoutMillis: options.idleTimeoutMillis,
    application_name: 'wartungs-api',
    ...(serverOptionen.length > 0
      ? { options: serverOptionen.join(' ') }
      : {}),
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
