/**
 * Initiales Schema für die Wartungs-App.
 *
 * Alle fachlichen Tabellen liegen im privaten Schema `app`, damit sie nicht
 * versehentlich über eine Supabase Data API (public) erreichbar sind.
 */

exports.up = (pgm) => {
  pgm.sql(`
    CREATE SCHEMA IF NOT EXISTS app;
    REVOKE ALL ON SCHEMA app FROM PUBLIC;

    CREATE TABLE app.benutzer (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      name text NOT NULL,
      email text NOT NULL,
      passwort_hash text NOT NULL,
      rolle text NOT NULL CHECK (rolle IN ('admin', 'techniker')),
      aktiv boolean NOT NULL DEFAULT true,
      erstellt_am timestamptz NOT NULL DEFAULT now(),
      aktualisiert_am timestamptz NOT NULL DEFAULT now()
    );
    CREATE UNIQUE INDEX benutzer_email_unique
      ON app.benutzer (lower(email));

    CREATE TABLE app.kunden (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      name text NOT NULL,
      nummer text NOT NULL,
      adresse text NOT NULL DEFAULT '',
      ansprechpartner text NOT NULL DEFAULT '',
      telefon text NOT NULL DEFAULT '',
      email text NOT NULL DEFAULT '',
      revision integer NOT NULL DEFAULT 1,
      erstellt_am timestamptz NOT NULL DEFAULT now(),
      aktualisiert_am timestamptz NOT NULL DEFAULT now(),
      geloescht_am timestamptz
    );
    CREATE UNIQUE INDEX kunden_nummer_unique
      ON app.kunden (lower(nummer)) WHERE geloescht_am IS NULL;

    CREATE TABLE app.bereiche (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      kunden_id uuid NOT NULL REFERENCES app.kunden (id),
      name text NOT NULL,
      beschreibung text NOT NULL DEFAULT '',
      revision integer NOT NULL DEFAULT 1,
      erstellt_am timestamptz NOT NULL DEFAULT now(),
      aktualisiert_am timestamptz NOT NULL DEFAULT now(),
      geloescht_am timestamptz
    );
    CREATE INDEX bereiche_kunden_id_idx ON app.bereiche (kunden_id);

    CREATE TABLE app.anlagen (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      bereiche_id uuid NOT NULL REFERENCES app.bereiche (id),
      name text NOT NULL,
      nummer text NOT NULL,
      typ text NOT NULL DEFAULT '',
      standort text NOT NULL DEFAULT '',
      beschreibung text NOT NULL DEFAULT '',
      foto_pfad text,
      revision integer NOT NULL DEFAULT 1,
      erstellt_am timestamptz NOT NULL DEFAULT now(),
      aktualisiert_am timestamptz NOT NULL DEFAULT now(),
      geloescht_am timestamptz
    );
    CREATE INDEX anlagen_bereiche_id_idx ON app.anlagen (bereiche_id);

    CREATE TABLE app.komponenten (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      anlagen_id uuid NOT NULL REFERENCES app.anlagen (id),
      name text NOT NULL,
      nummer text NOT NULL,
      stueckzahl integer NOT NULL DEFAULT 1 CHECK (stueckzahl >= 1),
      beschreibung text NOT NULL DEFAULT '',
      status text NOT NULL DEFAULT 'inOrdnung'
        CHECK (status IN ('inOrdnung', 'inBeobachtung', 'nichtInOrdnung')),
      status_geaendert_am timestamptz NOT NULL DEFAULT now(),
      revision integer NOT NULL DEFAULT 1,
      erstellt_am timestamptz NOT NULL DEFAULT now(),
      aktualisiert_am timestamptz NOT NULL DEFAULT now(),
      geloescht_am timestamptz
    );
    CREATE INDEX komponenten_anlagen_id_idx ON app.komponenten (anlagen_id);
    CREATE INDEX komponenten_status_idx ON app.komponenten (status);

    CREATE TABLE app.plan_symbole (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      name text NOT NULL,
      kategorie text NOT NULL DEFAULT 'allgemein',
      geometrie jsonb NOT NULL DEFAULT '{}'::jsonb,
      version integer NOT NULL DEFAULT 1,
      revision integer NOT NULL DEFAULT 1,
      erstellt_am timestamptz NOT NULL DEFAULT now(),
      aktualisiert_am timestamptz NOT NULL DEFAULT now(),
      geloescht_am timestamptz
    );

    CREATE TABLE app.plan_elemente (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      anlagen_id uuid NOT NULL REFERENCES app.anlagen (id),
      symbol_id uuid REFERENCES app.plan_symbole (id),
      komponenten_id uuid REFERENCES app.komponenten (id) ON DELETE SET NULL,
      x double precision NOT NULL DEFAULT 0,
      y double precision NOT NULL DEFAULT 0,
      breite double precision NOT NULL DEFAULT 100,
      hoehe double precision NOT NULL DEFAULT 100,
      rotation double precision NOT NULL DEFAULT 0,
      z_index integer NOT NULL DEFAULT 0,
      bezeichnung text NOT NULL DEFAULT '',
      eigenschaften jsonb NOT NULL DEFAULT '{}'::jsonb,
      revision integer NOT NULL DEFAULT 1,
      erstellt_am timestamptz NOT NULL DEFAULT now(),
      aktualisiert_am timestamptz NOT NULL DEFAULT now(),
      geloescht_am timestamptz
    );
    CREATE INDEX plan_elemente_anlagen_id_idx ON app.plan_elemente (anlagen_id);
    CREATE INDEX plan_elemente_komponenten_id_idx
      ON app.plan_elemente (komponenten_id);

    CREATE TABLE app.wartungshistorie (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      kunden_id uuid NOT NULL REFERENCES app.kunden (id),
      bereich_id uuid NOT NULL REFERENCES app.bereiche (id),
      anlage_id uuid NOT NULL REFERENCES app.anlagen (id),
      element_id uuid REFERENCES app.plan_elemente (id),
      komponente_id uuid NOT NULL REFERENCES app.komponenten (id),
      alter_status text NOT NULL,
      neuer_status text NOT NULL,
      techniker_id uuid NOT NULL REFERENCES app.benutzer (id),
      bemerkung text NOT NULL DEFAULT '',
      ereignet_am timestamptz NOT NULL,
      erstellt_am timestamptz NOT NULL DEFAULT now(),
      client_ereignis_id text NOT NULL UNIQUE,
      kunde_name text NOT NULL,
      bereich_name text NOT NULL,
      anlage_name text NOT NULL,
      element_bezeichnung text NOT NULL DEFAULT '',
      komponente_name text NOT NULL,
      komponente_nummer text NOT NULL
    );
    CREATE INDEX wartungshistorie_komponente_idx
      ON app.wartungshistorie (komponente_id, ereignet_am DESC);
    CREATE INDEX wartungshistorie_anlage_idx
      ON app.wartungshistorie (anlage_id, ereignet_am DESC);
    CREATE INDEX wartungshistorie_kunde_idx
      ON app.wartungshistorie (kunden_id, ereignet_am DESC);

    CREATE TABLE app.fotos (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      komponente_id uuid REFERENCES app.komponenten (id),
      historie_id uuid REFERENCES app.wartungshistorie (id),
      anlage_id uuid REFERENCES app.anlagen (id),
      dateipfad text NOT NULL,
      mime_typ text NOT NULL,
      aufgenommen_am timestamptz NOT NULL,
      techniker_id uuid NOT NULL REFERENCES app.benutzer (id),
      erstellt_am timestamptz NOT NULL DEFAULT now(),
      client_foto_id text UNIQUE
    );
    CREATE INDEX fotos_komponente_idx ON app.fotos (komponente_id);
    CREATE INDEX fotos_anlage_idx ON app.fotos (anlage_id);

    CREATE TABLE app.refresh_tokens (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      benutzer_id uuid NOT NULL REFERENCES app.benutzer (id) ON DELETE CASCADE,
      token_hash text NOT NULL UNIQUE,
      laeuft_ab_am timestamptz NOT NULL,
      erstellt_am timestamptz NOT NULL DEFAULT now(),
      widerrufen_am timestamptz
    );
    CREATE INDEX refresh_tokens_benutzer_idx
      ON app.refresh_tokens (benutzer_id);

    CREATE TABLE app.aenderungslog (
      seq bigserial PRIMARY KEY,
      entity text NOT NULL,
      entity_id uuid NOT NULL,
      operation text NOT NULL,
      revision integer NOT NULL,
      payload jsonb,
      geaendert_am timestamptz NOT NULL DEFAULT now(),
      akteur_id uuid REFERENCES app.benutzer (id)
    );
    CREATE INDEX aenderungslog_entity_idx
      ON app.aenderungslog (entity, entity_id);

    CREATE TABLE app.verarbeitete_operationen (
      client_op_id text PRIMARY KEY,
      benutzer_id uuid NOT NULL REFERENCES app.benutzer (id),
      ergebnis jsonb NOT NULL,
      verarbeitet_am timestamptz NOT NULL DEFAULT now()
    );

    CREATE OR REPLACE FUNCTION app.unveraenderlich() RETURNS trigger
    LANGUAGE plpgsql AS $$
    BEGIN
      RAISE EXCEPTION 'Dieser Datensatz ist unveränderlich'
        USING ERRCODE = '55000';
    END
    $$;

    CREATE TRIGGER wartungshistorie_unveraenderlich
      BEFORE UPDATE OR DELETE ON app.wartungshistorie
      FOR EACH ROW EXECUTE FUNCTION app.unveraenderlich();

    CREATE TRIGGER fotos_unveraenderlich
      BEFORE UPDATE OR DELETE ON app.fotos
      FOR EACH ROW EXECUTE FUNCTION app.unveraenderlich();
  `);
};

exports.down = (pgm) => {
  pgm.sql('DROP SCHEMA IF EXISTS app CASCADE;');
};
