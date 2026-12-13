/**
 * Berichte: erzeugte Wartungsberichte (Snapshot je Kunde/Bereich).
 *
 * Der Bericht wird auf dem Client erzeugt und als JSON-Snapshot (`daten`)
 * gespeichert; die Metadaten (Kunde, Bereich, Zeitraum, Erstellzeit) liegen
 * in eigenen Spalten für Liste und Suche. Sichtbarkeit und Löschen werden
 * serverseitig über `erstellt_von` gesteuert.
 */

exports.up = (pgm) => {
  pgm.sql(`
    CREATE TABLE app.berichte (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      kunde_name text NOT NULL,
      bereich_name text NOT NULL,
      kunde_nummer text NOT NULL DEFAULT '',
      zeitraum_von timestamptz,
      zeitraum_bis timestamptz,
      erstellt_am timestamptz NOT NULL DEFAULT now(),
      daten jsonb NOT NULL DEFAULT '{}'::jsonb,
      erstellt_von uuid REFERENCES app.benutzer (id),
      revision integer NOT NULL DEFAULT 1,
      aktualisiert_am timestamptz NOT NULL DEFAULT now(),
      geloescht_am timestamptz
    );
    CREATE INDEX berichte_erstellt_am_idx
      ON app.berichte (erstellt_am DESC);
    CREATE INDEX berichte_erstellt_von_idx
      ON app.berichte (erstellt_von);
  `);
};

exports.down = (pgm) => {
  pgm.sql(`
    DROP INDEX IF EXISTS app.berichte_erstellt_von_idx;
    DROP INDEX IF EXISTS app.berichte_erstellt_am_idx;
    DROP TABLE IF EXISTS app.berichte;
  `);
};
