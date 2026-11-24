/**
 * Anlagentypen als Vorlage für Anlagen: ein Typ (z. B. "Rollenbahn") bündelt
 * Standardkomponenten (Motor, Antriebskette, Transportrollen, ...) und kann
 * optional mit einer Anlagenvorlage (Plan-Symbol) verknüpft sein.
 */

exports.up = (pgm) => {
  pgm.sql(`
    CREATE TABLE app.anlagentypen (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      name text NOT NULL,
      beschreibung text NOT NULL DEFAULT '',
      vorlage_id uuid REFERENCES app.plan_symbole (id),
      revision integer NOT NULL DEFAULT 1,
      erstellt_am timestamptz NOT NULL DEFAULT now(),
      aktualisiert_am timestamptz NOT NULL DEFAULT now(),
      geloescht_am timestamptz
    );
    CREATE INDEX anlagentypen_vorlage_idx ON app.anlagentypen (vorlage_id);

    CREATE TABLE app.anlagentyp_komponenten (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      anlagentyp_id uuid NOT NULL REFERENCES app.anlagentypen (id)
        ON DELETE CASCADE,
      name text NOT NULL,
      nummer text NOT NULL DEFAULT '',
      stueckzahl integer NOT NULL DEFAULT 1,
      beschreibung text NOT NULL DEFAULT '',
      reihenfolge integer NOT NULL DEFAULT 0
    );
    CREATE INDEX anlagentyp_komponenten_typ_idx
      ON app.anlagentyp_komponenten (anlagentyp_id);
  `);
};

exports.down = (pgm) => {
  pgm.sql(`
    DROP TABLE IF EXISTS app.anlagentyp_komponenten;
    DROP TABLE IF EXISTS app.anlagentypen;
  `);
};
