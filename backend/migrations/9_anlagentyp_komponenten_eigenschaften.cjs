/**
 * Standardkomponenten eines Anlagentyps können aus einer Komponentenvorlage
 * übernommen werden. Die Felder der Vorlage (mit Musterwerten) werden als
 * `eigenschaften` gespeichert und beim Anlegen einer Anlage auf die neuen
 * Komponenten übertragen.
 */

exports.up = (pgm) => {
  pgm.sql(`
    ALTER TABLE app.anlagentyp_komponenten
      ADD COLUMN eigenschaften jsonb NOT NULL DEFAULT '{}'::jsonb;
  `);
};

exports.down = (pgm) => {
  pgm.sql(`
    ALTER TABLE app.anlagentyp_komponenten
      DROP COLUMN IF EXISTS eigenschaften;
  `);
};
