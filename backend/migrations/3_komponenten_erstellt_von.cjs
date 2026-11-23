/**
 * Ersteller einer Komponente.
 *
 * Techniker dürfen nur Komponenten löschen, die sie selbst angelegt haben.
 * Bestehende Komponenten bleiben ohne Ersteller und sind damit nur für
 * Administratoren löschbar.
 */

exports.up = (pgm) => {
  pgm.sql(`
    ALTER TABLE app.komponenten
      ADD COLUMN erstellt_von uuid REFERENCES app.benutzer (id);

    CREATE INDEX komponenten_erstellt_von_idx
      ON app.komponenten (erstellt_von);
  `);
};

exports.down = (pgm) => {
  pgm.sql(`
    DROP INDEX IF EXISTS app.komponenten_erstellt_von_idx;
    ALTER TABLE app.komponenten DROP COLUMN IF EXISTS erstellt_von;
  `);
};
