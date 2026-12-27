import type { ClientRateLimitInfo, Store } from 'express-rate-limit';

import type { Database } from '../db/pool.js';

/** Anteil der Aufrufe, bei denen abgelaufene Zähler aufgeräumt werden. */
const AUFRAEUM_WAHRSCHEINLICHKEIT = 0.01;

/**
 * Rate-Limit-Store auf Basis von PostgreSQL.
 *
 * Nötig, weil der Standard-MemoryStore nur pro Cloud-Run-Instanz gilt und bei
 * mehreren Instanzen umgangen werden könnte. Die Zähler liegen in
 * `app.rate_limit`; `increment` ist ein atomares UPSERT inkl. Fenster-Reset,
 * sodass parallele Anfragen korrekt zählen.
 */
export class PostgresRateLimitStore implements Store {
  /** Zähler liegen zentral in der Datenbank, nicht je Instanz. */
  localKeys = false;

  readonly prefix: string;

  constructor(
    private readonly db: Database,
    prefix: string,
    private readonly windowSeconds: number,
  ) {
    this.prefix = prefix;
  }

  private schluessel(key: string): string {
    return `${this.prefix}:${key}`;
  }

  async increment(key: string): Promise<ClientRateLimitInfo> {
    const { rows } = await this.db.query<{
      zaehler: number;
      laeuft_ab_am: Date;
    }>(
      `INSERT INTO app.rate_limit (schluessel, zaehler, laeuft_ab_am)
       VALUES ($1, 1, now() + make_interval(secs => $2::double precision))
       ON CONFLICT (schluessel) DO UPDATE SET
         zaehler = CASE
           WHEN app.rate_limit.laeuft_ab_am <= now() THEN 1
           ELSE app.rate_limit.zaehler + 1
         END,
         laeuft_ab_am = CASE
           WHEN app.rate_limit.laeuft_ab_am <= now()
             THEN now() + make_interval(secs => $2::double precision)
           ELSE app.rate_limit.laeuft_ab_am
         END
       RETURNING zaehler, laeuft_ab_am`,
      [this.schluessel(key), this.windowSeconds],
    );

    void this.raeumeGelegentlichAuf();

    const zeile = rows[0];

    return {
      totalHits: zeile?.zaehler ?? 1,
      resetTime: zeile?.laeuft_ab_am,
    };
  }

  async decrement(key: string): Promise<void> {
    await this.db.query(
      `UPDATE app.rate_limit
          SET zaehler = GREATEST(zaehler - 1, 0)
        WHERE schluessel = $1`,
      [this.schluessel(key)],
    );
  }

  async resetKey(key: string): Promise<void> {
    await this.db.query('DELETE FROM app.rate_limit WHERE schluessel = $1', [
      this.schluessel(key),
    ]);
  }

  async resetAll(): Promise<void> {
    await this.db.query('DELETE FROM app.rate_limit');
  }

  /** Räumt selten abgelaufene Zähler auf (best effort, ohne await). */
  private async raeumeGelegentlichAuf(): Promise<void> {
    if (Math.random() >= AUFRAEUM_WAHRSCHEINLICHKEIT) return;

    try {
      await this.db.query(
        `DELETE FROM app.rate_limit
          WHERE laeuft_ab_am < now() - interval '1 hour'`,
      );
    } catch {
      // Aufräumen darf Anfragen nicht beeinflussen.
    }
  }
}
