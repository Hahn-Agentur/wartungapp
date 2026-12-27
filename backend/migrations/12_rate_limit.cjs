/**
 * Zähler für das Rate-Limiting.
 *
 * Liegt in der Datenbank, damit die Begrenzung über mehrere Cloud-Run-Instanzen
 * hinweg gilt (der Standard-MemoryStore zählt nur pro Instanz).
 */

exports.up = (pgm) => {
  pgm.sql(`
    CREATE TABLE app.rate_limit (
      schluessel text PRIMARY KEY,
      zaehler integer NOT NULL,
      laeuft_ab_am timestamptz NOT NULL
    );
    CREATE INDEX rate_limit_laeuft_ab_idx ON app.rate_limit (laeuft_ab_am);
  `);
};

exports.down = (pgm) => {
  pgm.sql(`
    DROP INDEX IF EXISTS app.rate_limit_laeuft_ab_idx;
    DROP TABLE IF EXISTS app.rate_limit;
  `);
};
