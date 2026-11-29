/**
 * Komponentenvorlagen: eine Vorlage (z. B. "Antriebswelle") bündelt frei
 * definierbare Felder (Name, Typ text/zahl/auswahl, Optionen, Musterwert).
 * Zusätzlich erhalten Komponenten ein `eigenschaften`-JSON, um die mit der
 * Vorlage vorbefüllten Werte zu speichern.
 */

exports.up = (pgm) => {
  pgm.sql(`
    CREATE TABLE app.komponenten_vorlagen (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      name text NOT NULL,
      beschreibung text NOT NULL DEFAULT '',
      revision integer NOT NULL DEFAULT 1,
      erstellt_am timestamptz NOT NULL DEFAULT now(),
      aktualisiert_am timestamptz NOT NULL DEFAULT now(),
      geloescht_am timestamptz
    );

    CREATE TABLE app.komponenten_vorlage_felder (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      vorlage_id uuid NOT NULL REFERENCES app.komponenten_vorlagen (id)
        ON DELETE CASCADE,
      name text NOT NULL,
      typ text NOT NULL DEFAULT 'text'
        CHECK (typ IN ('text', 'zahl', 'auswahl')),
      optionen jsonb NOT NULL DEFAULT '[]'::jsonb,
      muster text NOT NULL DEFAULT '',
      reihenfolge integer NOT NULL DEFAULT 0
    );
    CREATE INDEX komponenten_vorlage_felder_vorlage_idx
      ON app.komponenten_vorlage_felder (vorlage_id);

    ALTER TABLE app.komponenten
      ADD COLUMN eigenschaften jsonb NOT NULL DEFAULT '{}'::jsonb;
  `);
};

exports.down = (pgm) => {
  pgm.sql(`
    ALTER TABLE app.komponenten DROP COLUMN IF EXISTS eigenschaften;
    DROP TABLE IF EXISTS app.komponenten_vorlage_felder;
    DROP TABLE IF EXISTS app.komponenten_vorlagen;
  `);
};
