/**
 * Entfernt das Feld "Standort" aus den Anlagen.
 */

exports.up = (pgm) => {
  pgm.sql(`
    ALTER TABLE app.anlagen DROP COLUMN IF EXISTS standort;
  `);
};

exports.down = (pgm) => {
  pgm.sql(`
    ALTER TABLE app.anlagen
      ADD COLUMN standort text NOT NULL DEFAULT '';
  `);
};
