/**
 * Anlagenpläne pro Bereich.
 *
 * Ein Plan gehört zu genau einem Bereich und enthält mehrere Anlagen.
 * Planelemente können als Entwurf ohne Anlagenverknüpfung gespeichert werden
 * und tragen eine Kopie ihrer Skizzen-Geometrie.
 */

exports.up = (pgm) => {
  pgm.sql(`
    CREATE TABLE app.anlagenplaene (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      bereich_id uuid NOT NULL REFERENCES app.bereiche (id),
      name text NOT NULL,
      breite double precision NOT NULL DEFAULT 420,
      hoehe double precision NOT NULL DEFAULT 297,
      raster double precision NOT NULL DEFAULT 10,
      revision integer NOT NULL DEFAULT 1,
      erstellt_am timestamptz NOT NULL DEFAULT now(),
      aktualisiert_am timestamptz NOT NULL DEFAULT now(),
      geloescht_am timestamptz
    );
    CREATE UNIQUE INDEX anlagenplaene_bereich_unique
      ON app.anlagenplaene (bereich_id) WHERE geloescht_am IS NULL;

    ALTER TABLE app.plan_elemente
      ADD COLUMN plan_id uuid REFERENCES app.anlagenplaene (id),
      ADD COLUMN geometrie jsonb NOT NULL DEFAULT '{}'::jsonb;

    -- Bestehende Elemente (falls vorhanden) einem Plan ihres Bereichs zuordnen.
    INSERT INTO app.anlagenplaene (bereich_id, name)
    SELECT DISTINCT a.bereiche_id, b.name || ' – Anlagenplan'
      FROM app.plan_elemente pe
      JOIN app.anlagen a ON a.id = pe.anlagen_id
      JOIN app.bereiche b ON b.id = a.bereiche_id
     WHERE NOT EXISTS (
       SELECT 1
         FROM app.anlagenplaene p
        WHERE p.bereich_id = a.bereiche_id
          AND p.geloescht_am IS NULL
     );

    UPDATE app.plan_elemente pe
       SET plan_id = p.id
      FROM app.anlagen a, app.anlagenplaene p
     WHERE pe.anlagen_id = a.id
       AND p.bereich_id = a.bereiche_id
       AND p.geloescht_am IS NULL
       AND pe.plan_id IS NULL;

    ALTER TABLE app.plan_elemente
      ALTER COLUMN plan_id SET NOT NULL,
      ALTER COLUMN anlagen_id DROP NOT NULL;

    CREATE INDEX plan_elemente_plan_id_idx ON app.plan_elemente (plan_id);

    -- Eindeutigkeit nur für verknüpfte, nicht gelöschte Elemente.
    DELETE FROM app.plan_elemente a
     USING app.plan_elemente b
     WHERE a.id > b.id
       AND a.plan_id = b.plan_id
       AND a.anlagen_id = b.anlagen_id
       AND a.anlagen_id IS NOT NULL
       AND a.geloescht_am IS NULL
       AND b.geloescht_am IS NULL;

    CREATE UNIQUE INDEX plan_elemente_plan_anlage_unique
      ON app.plan_elemente (plan_id, anlagen_id)
      WHERE anlagen_id IS NOT NULL AND geloescht_am IS NULL;

    ALTER TABLE app.plan_symbole
      ADD COLUMN schluessel text,
      ADD COLUMN standard_breite double precision NOT NULL DEFAULT 100,
      ADD COLUMN standard_hoehe double precision NOT NULL DEFAULT 100,
      ADD COLUMN empfohlener_anlagentyp text;

    CREATE UNIQUE INDEX plan_symbole_schluessel_unique
      ON app.plan_symbole (schluessel)
      WHERE schluessel IS NOT NULL;
  `);
};

exports.down = (pgm) => {
  pgm.sql(`
    DELETE FROM app.plan_elemente WHERE anlagen_id IS NULL;
    DROP INDEX IF EXISTS app.plan_elemente_plan_anlage_unique;
    DROP INDEX IF EXISTS app.plan_elemente_plan_id_idx;
    ALTER TABLE app.plan_elemente DROP COLUMN IF EXISTS geometrie;
    ALTER TABLE app.plan_elemente DROP COLUMN IF EXISTS plan_id;
    ALTER TABLE app.plan_elemente ALTER COLUMN anlagen_id SET NOT NULL;

    DROP INDEX IF EXISTS app.plan_symbole_schluessel_unique;
    ALTER TABLE app.plan_symbole
      DROP COLUMN IF EXISTS empfohlener_anlagentyp,
      DROP COLUMN IF EXISTS standard_hoehe,
      DROP COLUMN IF EXISTS standard_breite,
      DROP COLUMN IF EXISTS schluessel;

    DROP TABLE IF EXISTS app.anlagenplaene;
  `);
};
