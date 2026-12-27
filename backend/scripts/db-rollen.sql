-- Laufzeit-Rolle für die API: nur DML auf Schema `app`, KEIN DDL.
--
-- Die API verbindet sich in Produktion NICHT als Schema-Owner, sondern als
-- `wartungs_app`. Migrationen laufen weiterhin als Owner (eigene Verbindung,
-- Secret `DATABASE_URL_MIGRATE`).
--
-- Ausführen als Owner-/Migrationsrolle, z. B.:
--   psql "$DATABASE_URL_MIGRATE" -f backend/scripts/db-rollen.sql
--
-- Danach das Passwort setzen (NICHT hier ablegen – in Secret Manager):
--   ALTER ROLE wartungs_app WITH PASSWORD '<starkes-passwort>';
-- und die Runtime-Verbindung als DATABASE_URL verwenden:
--   postgres://wartungs_app:<passwort>@<host>:5432/postgres
--
-- Wiederholtes Ausführen ist unkritisch (idempotent).

-- 1) Rolle anlegen (idempotent).
DO $$
BEGIN
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'wartungs_app') THEN
    CREATE ROLE wartungs_app LOGIN;
  END IF;
END
$$;

-- 2) Schema-Zugriff.
GRANT USAGE ON SCHEMA app TO wartungs_app;

-- 3) Lesen überall (nötig für SELECT und INSERT ... RETURNING).
GRANT SELECT ON ALL TABLES IN SCHEMA app TO wartungs_app;

-- 4) Schreiben: Stammdaten/Pläne/Wartungen/Berichte/Anlagen/Sitzungen.
--    Soft-Delete läuft als UPDATE; benutzer/refresh_tokens werden ebenfalls
--    geändert.
GRANT INSERT, UPDATE ON ALL TABLES IN SCHEMA app TO wartungs_app;

-- 5) Harte Löschungen nur dort, wo der Code wirklich löscht
--    (Kindzeilen ersetzen, abgelaufene Tokens und Rate-Limit-Zähler aufräumen).
GRANT DELETE ON
  app.anlagentyp_komponenten,
  app.komponenten_vorlage_felder,
  app.refresh_tokens
TO wartungs_app;

-- app.rate_limit entsteht erst mit Migration 12. Damit das Skript auch davor
-- (idempotent) läuft, die Zeile absichern; nach der Migration erneut ausführen.
DO $$
BEGIN
  IF to_regclass('app.rate_limit') IS NOT NULL THEN
    EXECUTE 'GRANT DELETE ON app.rate_limit TO wartungs_app';
  END IF;
END
$$;

-- 6) Append-only-Tabellen dürfen nur lesen/einfügen (Trigger erzwingen das
--    zusätzlich; das Entziehen der Rechte ist die zweite Absicherung).
REVOKE UPDATE ON
  app.wartungshistorie,
  app.fotos,
  app.aenderungslog
FROM wartungs_app;

-- 7) Sequenzen (u. a. aenderungslog_seq_seq aus `bigserial`).
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA app TO wartungs_app;

-- 8) Künftige Objekte, die die Migrationsrolle anlegt, automatisch freigeben.
ALTER DEFAULT PRIVILEGES IN SCHEMA app
  GRANT SELECT ON TABLES TO wartungs_app;
ALTER DEFAULT PRIVILEGES IN SCHEMA app
  GRANT INSERT, UPDATE ON TABLES TO wartungs_app;
ALTER DEFAULT PRIVILEGES IN SCHEMA app
  GRANT USAGE, SELECT ON SEQUENCES TO wartungs_app;

-- Prüfen (optional): Die Rolle darf keine Tabellen anlegen.
--   SET ROLE wartungs_app;
--   CREATE TABLE app.sollte_scheitern (id int);  -- muss fehlschlagen
--   RESET ROLE;
