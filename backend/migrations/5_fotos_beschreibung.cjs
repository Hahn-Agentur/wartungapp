/**
 * Beschreibung für Komponenten-Fotos.
 *
 * Die Beschreibung wird beim Hochladen gesetzt und geräteübergreifend
 * mitgeliefert. Wie der übrige Datensatz ist sie append-only: spätere
 * Änderungen bleiben vorerst clientseitig.
 */

exports.up = (pgm) => {
  pgm.sql(`
    ALTER TABLE app.fotos
      ADD COLUMN beschreibung text NOT NULL DEFAULT '';
  `);
};

exports.down = (pgm) => {
  pgm.sql(`
    ALTER TABLE app.fotos DROP COLUMN IF EXISTS beschreibung;
  `);
};
