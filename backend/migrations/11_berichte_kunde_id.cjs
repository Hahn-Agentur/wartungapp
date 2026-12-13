/**
 * Berichte: Referenz auf den Kunden ergänzen.
 *
 * Der Kundenname im Bericht ist ein Snapshot; `kunde_id` erlaubt das Filtern
 * nach Kunde (z. B. im Such-Screen), ohne sich auf umbenannte Kunden zu
 * verlassen. Bestehende Berichte haben `kunde_id = NULL`.
 */

exports.up = (pgm) => {
  pgm.sql(`
    ALTER TABLE app.berichte
      ADD COLUMN kunde_id uuid REFERENCES app.kunden (id);
    CREATE INDEX berichte_kunde_id_idx ON app.berichte (kunde_id);
  `);
};

exports.down = (pgm) => {
  pgm.sql(`
    DROP INDEX IF EXISTS app.berichte_kunde_id_idx;
    ALTER TABLE app.berichte DROP COLUMN IF EXISTS kunde_id;
  `);
};
