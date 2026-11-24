/**
 * Wartungsplaner: geplante Wartungen (Aufträge) mit Zuweisung an Kunde,
 * Bereich und Techniker sowie Zeitraum.
 *
 * Historie-Einträge können einer Wartung zugeordnet werden, damit der
 * Fortschritt ("Komponente während dieser Wartung geprüft") nachvollziehbar
 * ist. Datumswerte werden als ISO-Text (YYYY-MM-DD) gespeichert.
 */

exports.up = (pgm) => {
  pgm.sql(`
    CREATE TABLE app.wartungen (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      kunden_id uuid NOT NULL REFERENCES app.kunden (id),
      bereich_id uuid NOT NULL REFERENCES app.bereiche (id),
      techniker_id uuid NOT NULL REFERENCES app.benutzer (id),
      titel text NOT NULL DEFAULT '',
      beschreibung text NOT NULL DEFAULT '',
      start_datum text NOT NULL,
      end_datum text NOT NULL,
      status text NOT NULL DEFAULT 'geplant'
        CHECK (status IN ('geplant', 'inArbeit', 'abgeschlossen')),
      abgeschlossen_am timestamptz,
      erstellt_von uuid REFERENCES app.benutzer (id),
      revision integer NOT NULL DEFAULT 1,
      erstellt_am timestamptz NOT NULL DEFAULT now(),
      aktualisiert_am timestamptz NOT NULL DEFAULT now(),
      geloescht_am timestamptz,
      CHECK (end_datum >= start_datum)
    );
    CREATE INDEX wartungen_techniker_idx ON app.wartungen (techniker_id);
    CREATE INDEX wartungen_bereich_idx ON app.wartungen (bereich_id);
    CREATE INDEX wartungen_kunden_idx ON app.wartungen (kunden_id);

    ALTER TABLE app.wartungshistorie
      ADD COLUMN wartung_id uuid REFERENCES app.wartungen (id);
    CREATE INDEX wartungshistorie_wartung_idx
      ON app.wartungshistorie (wartung_id);
  `);
};

exports.down = (pgm) => {
  pgm.sql(`
    DROP INDEX IF EXISTS app.wartungshistorie_wartung_idx;
    ALTER TABLE app.wartungshistorie DROP COLUMN IF EXISTS wartung_id;
    DROP TABLE IF EXISTS app.wartungen;
  `);
};
