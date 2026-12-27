# wartungs_app

Native Android-Tablet-App (Flutter) für Wartungsmanagement, inklusive
Node.js/Express-Backend und PostgreSQL.

## Struktur

- `lib/` – Flutter-App (Riverpod, Drift/SQLite für Offline-Daten)
- `backend/` – REST-API (Node.js + Express + TypeScript)
- `backend/migrations/` – SQL-Schema im privaten Schema `app`
- `docker-compose.yml` – PostgreSQL + API für die lokale Entwicklung

## Voraussetzungen

- Flutter (stable) mit Android-SDK
- Node.js >= 22 und npm
- Optional: Docker + Docker Compose (Alternative zur eingebetteten Dev-DB)

## App starten

Voraussetzung: Das Backend läuft (siehe unten) und ist vom Tablet aus erreichbar.

```bash
flutter pub get
flutter run -d <android-tablet-geraet> \
  --dart-define=API_BASE_URL=http://192.168.1.10:3000
```

Im Android-Emulator zeigt die Standard-URL `http://10.0.2.2:3000` auf den
Host-Rechner; dann genügt `flutter run`.

Anmeldung mit den Demozugängen (siehe `backend/`). Die App lädt Kunden,
Bereiche, Anlagen und Komponenten aus der API. Admins verwalten Stammdaten,
Pläne und Benutzer; Techniker dürfen Komponenten anlegen/bearbeiten, den
Status ändern, Bemerkungen und Fotos hinzufügen sowie eigene Komponenten
löschen.

Klartext-HTTP ist ausschließlich im Debug-Build erlaubt. Für Release-Builds
muss die API über HTTPS erreichbar sein.

Nur Android ist ein unterstütztes Ziel (Tablet). Standard ist freie Drehung;
nur der Anlagenplan-Editor erzwingt Querformat.

### Login bleibt hängen / kein Request im Backend

- Die App nutzt im Debug-Build **HTTP**, nicht HTTPS:
  `--dart-define=API_BASE_URL=http://192.168.1.10:3000`
- `https://` gegen den Express-Server führt zu einem hängenden TLS-Handshake.
- Im Tablet-Browser `http://<PC-IP>:3000/health` öffnen.
- Im Login-Screen gibt es den Button **„Verbindung testen“**.
- Requests brechen nach 10 Sekunden mit einer klaren Fehlermeldung ab.
- Firewall ggf. freigeben: `sudo ufw allow 3000/tcp`.

## Backend lokal starten

### Variante 1: eingebettetes PostgreSQL (ohne Docker)

`embedded-postgres` startet echte PostgreSQL-Binaries im Benutzerverzeichnis.
Die Daten liegen in `backend/.pgdata` (gitignored) und überleben Neustarts.

```bash
cd backend
cp .env.example .env
npm install

# Terminal 1 – Datenbank starten (bleibt im Vordergrund)
npm run db:start

# Terminal 2 – Schema und Demodaten anlegen, dann API starten
npm run migrate
npm run db:seed
npm run dev
```

Falls `npm install` Build-Scripts blockiert, einmalig freigeben:

```bash
npm install-scripts approve @embedded-postgres/linux-x64
```

Weitere Befehle:

| Befehl | Zweck |
|---|---|
| `npm run db:start` | lokale PostgreSQL auf `localhost:5432` starten |
| `npm run db:reset` | Datenverzeichnis löschen (DB vorher stoppen) |
| `npm run db:seed` | Demobenutzer und Beispieldaten anlegen |
| `npm run migrate` | Migrationen anwenden |
| `npm run migrate:down` | letzte Migration zurückrollen |

Demozugänge nach `db:seed`:

| Rolle | E-Mail | Passwort |
|---|---|---|
| Admin | `admin@wartung.local` | `admin1234` |
| Techniker | `techniker@wartung.local` | `techniker1234` |

Healthcheck: `GET http://localhost:3000/health` →
`{"status":"ok","database":"up"}`

### Variante 2: Docker

```bash
docker compose up --build
```

API: `http://localhost:3000`, PostgreSQL: `localhost:5432`
(Benutzer/Passwort/DB: `wartung`). Fotos werden in Supabase Storage abgelegt
(lokaler Fallback: Volume `uploads`).
Migrationen und Demodaten einmalig vom Host aus anwenden:

```bash
cd backend
npm run migrate
npm run db:seed
```

## API (M1)

Alle Routen außer Login/Refresh/Health erwarten
`Authorization: Bearer <accessToken>`.

| Bereich | Routen |
|---|---|
| Auth | `POST /api/auth/login`, `POST /api/auth/refresh`, `POST /api/auth/logout`, `GET /api/me` |
| Benutzer (Admin) | `GET/POST /api/benutzer`, `PATCH /api/benutzer/:id` |
| Stammdaten | `GET/POST /api/kunden`, `/api/bereiche`, `/api/anlagen`, `/api/komponenten`, `/api/plan-elemente`, `/api/plan-symbole`; jeweils `GET/PATCH/DELETE /:id` |
| Wartung | `POST /api/komponenten/:id/status`, `GET /api/wartungshistorie` |
| Berichte | `GET /api/berichte?kundeId=&von=&bis=` (Liste, nur Metadaten), `GET /api/berichte/:id` (vollständig), `POST /api/berichte`, `DELETE /api/berichte/:id` |
| Fotos | `POST /api/fotos` (multipart, Feld `foto`), `GET /api/fotos`, `GET /api/fotos/:id/datei` |
| Sync | `GET /api/sync/snapshot`, `GET /api/sync/changes?since=`, `POST /api/sync/push` |

- Schreibrechte für Stammdaten/Pläne: nur `admin`.
- `techniker` darf Status ändern, Bemerkungen und Fotos hinzufügen sowie lesen.
- Historie und Fotos sind per DB-Trigger unveränderlich (append-only).
- Updates akzeptieren `baseRevision`; bei Abweichung antwortet die API mit `409`
  und dem aktuellen Serverstand.
- Sync-Push ist über `clientOpId` idempotent.
- Tabellen liegen im Schema `app`, nicht in `public`.

## Offline & Synchronisierung

- Stammdaten werden als Snapshot (`GET /api/sync/snapshot`) geladen und lokal
  gecacht; bei Netzfehlern greift der Cache.
- Schreibzugriffe laufen online über `POST /api/sync/push`. Schlägt der Aufruf
  mangels Verbindung fehl, merkt die App die Operation in einer lokalen Outbox
  und reicht sie später nach (optimistische Anzeige im UI).
- Die Kopfzeile zeigt Offline-Zustand, Anzahl ausstehender Änderungen und
  Sync-Konflikte. Konflikte (z. B. `baseRevision`-Abweichung) lassen sich im
  Dialog „Server übernehmen / Lokal behalten“ auflösen.
- Offline aufgenommene Fotos werden lokal gespeichert und automatisch
  hochgeladen, sobald die Verbindung wieder steht.
- Beim Aktualisieren lädt die App nur die Änderungen seit dem letzten Cursor
  (`GET /api/sync/changes?since=`) und pflegt den lokalen Snapshot inkrementell.
  Enthält ein Delta eine Löschung, wird der vollständige Snapshot neu geladen.
- Der Snapshot-Cursor wird serverseitig **vor** den Datenabfragen gelesen, damit
  zwischen Datenstand und Cursor keine Änderung verloren geht.
- Berichte werden serverseitig gespeichert (`GET/POST/DELETE /api/berichte`) und
  lokal zwischengespeichert; offline sind sie aus dem Cache lesbar.

### Supabase / gehostetes PostgreSQL

Das Backend verbindet sich per `pg` direkt mit PostgreSQL. Für Supabase:

1. Connection-String in `DATABASE_URL` eintragen, `DATABASE_SSL=true` setzen.
2. Für Migrationen den Direct-/Session-Pooler-String verwenden.
3. Data API (PostgREST) deaktivieren oder `anon`/`authenticated` alle Rechte
   auf Schema `app` entziehen; das Backend verbindet sich als Owner-Rolle.
4. Keine Supabase-SDKs in der App und keinen Service-Role-Key im Backend.

Pool und Timeouts: `DB_POOL_MAX` je Instanz klein halten (`DB_POOL_MAX` ×
max. Cloud-Run-Instanzen ≤ Supabase-Verbindungslimit; beim Pooler zählt dessen
Limit). Verbindungsaufbau/-idle über `DB_CONNECT_TIMEOUT_MS`/`DB_IDLE_TIMEOUT_MS`,
serverseitig `statement_timeout`/`idle_in_transaction_session_timeout` über
`DB_STATEMENT_TIMEOUT_MS`/`DB_IDLE_TX_TIMEOUT_MS`.

Für die Entwicklung bleibt die lokale Datenbank die schnellere Wahl.

## Deployment (Cloud Run + Firebase Hosting)

Die API läuft als Container auf **Google Cloud Run** (Service `wartungs-api`,
Region `europe-west3`); die Datenbank ist gehostetes PostgreSQL (Supabase),
Fotos liegen in Supabase Storage. Davor liegt **Firebase Hosting** (Projekt
`wartungmanagement`) als öffentlicher Reverse-Proxy.

Secrets kommen aus dem Secret Manager (nicht ins Image): `DATABASE_URL`,
`JWT_SECRET`, `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`; dazu die Env-Vars
`NODE_ENV=production`, `DATABASE_SSL=true` und `RATE_LIMIT_STORE=postgres`
(geteilter Rate-Limit-Zähler in der Datenbank, damit das Limit über alle
Instanzen gilt). `GET /health` prüft die DB (für Uptime-Checks/Alarme);
`GET /livez` dient als Cloud-Run-Probe (siehe „Monitoring & Logging").

API bauen und deployen (aus dem Repo-Wurzelverzeichnis):

```bash
gcloud builds submit --config backend/cloudbuild.yaml \
  --substitutions=SHORT_SHA=$(git rev-parse --short HEAD)
```

Das baut/pusht das Image (Artifact Registry) und deployt den Service
`wartungs-api` (`--port=8080`, `--allow-unauthenticated`) sowie den Job
`wartungs-api-migrate`. Region/Service sind über Substitutions (`_REGION`/
`_SERVICE`) einstellbar; das Image-Target `_IMAGE` ist fest auf
`europe-west3-docker.pkg.dev/wartungmanagement/wartungs-api/wartungs-api`
gesetzt (in `substitutions:` werden keine Variablen aufgelöst – auch nicht
Built-ins wie `$PROJECT_ID`).

Migrationen laufen **nicht** beim Start und werden als separater Job
ausgeführt:

```bash
gcloud run jobs execute wartungs-api-migrate --region europe-west3
```

### Automatisiertes Deployment & Rollback

Optional lässt sich der Build per Cloud-Build-Trigger auf jeden Push auf `master`
auslösen (GitHub-Verbindung in Cloud Build, 2. Generation):

```bash
gcloud builds triggers create github \
  --name=wartungs-api-deploy \
  --repo-name=wartungapp --repo-owner=Hahn-Agentur \
  --branch-pattern='^master$' \
  --build-config=backend/cloudbuild.yaml
```

Die **Migration bleibt bewusst manuell** (`gcloud run jobs execute
wartungs-api-migrate …`), damit kein Schemawechsel unbeaufsichtigt passiert.

Rollback: vorherige (gesunde) Revision auf 100 % Traffic schieben:

```bash
gcloud run revisions list --service wartungs-api --region europe-west3
gcloud run services update-traffic wartungs-api --region europe-west3 \
  --to-revisions=<REVISION>=100
```

Migrations-Rollback: das Image der Vorgänger-Revision ausführen
(`gcloud run jobs execute …` mit älterem Tag) oder die `down()`-Funktion der
Migration nutzen; bei fehlgeschlagener Migration den Job-Log prüfen.

Firebase Hosting (Reverse-Proxy auf Cloud Run):

```bash
firebase deploy --only hosting
```

Konfiguration in `firebase.json`/`.firebaserc`; der Rewrite `**` zeigt auf den
Service `wartungs-api` in `europe-west3`. Ohne Supabase-Storage-Vars fällt der
Foto-Speicher auf das lokale, auf Cloud Run nicht persistente `UPLOAD_DIR`
zurück – Storage-Vars daher setzen.

Die App spricht die API-URL über `--dart-define=API_BASE_URL=...` an (Release:
HTTPS), z. B. `https://wartungmanagement.web.app`.

### Datenbankrollen trennen

Die API verbindet sich in Produktion mit einer eingeschränkten **Laufzeitrolle**
(`wartungs_app`: nur DML auf Schema `app`, kein DDL). Migrationen laufen als
**Owner-/Migrationsrolle** mit eigener Verbindung.

```bash
# 1. Rolle + Rechte anlegen (als Owner/Migrationsrolle ausführen)
psql "$DATABASE_URL_MIGRATE" -f backend/scripts/db-rollen.sql

# 2. Passwort setzen (z. B. im Supabase-SQL-Editor oder per psql)
#    ALTER ROLE wartungs_app WITH PASSWORD '<starkes-passwort>';
```

Secrets:
- `supabase-database-url` → `postgres://wartungs_app:<passwort>@<host>:5432/postgres`
  (Runtime-Rolle, für den API-Service).
- `supabase-database-url-migrate` → Owner-Verbindung (nur für den
  Migrations-Job; siehe `backend/cloudbuild.yaml`).

Ohne diese Trennung verbindet sich die API als Owner und könnte das Schema
verändern.

Nach neuen Migrationen die Rollen-Rechte einmalig nachziehen (idempotent), z. B.
für `DELETE` auf `app.rate_limit`:

```bash
psql "$DATABASE_URL_MIGRATE" -f backend/scripts/db-rollen.sql
```

### Monitoring & Logging

- **Strukturiertes Logging:** Jede Anfrage wird als JSON-Zeile protokolliert
  (`requestId`, Methode, Pfad, Status, Dauer, IP); `warn`/`error` gehen nach
  stderr. Ausführlichkeit über `LOG_LEVEL` (`debug|info|warn|error|silent`).
- **Request-ID:** Der Header `x-request-id` wird übernommen oder erzeugt und in
  der Antwort zurückgegeben – dient der Zuordnung in Cloud Logging.
- **Probes:** Cloud Run nutzt `GET /livez` (nur Prozess, ohne DB) als Startup-
  und Liveness-Probe (in `backend/cloudbuild.yaml` gesetzt). `GET /health`
  prüft die Datenbank und ist für Uptime-Checks/Alarme gedacht.
- **Alarme:** `backend/scripts/monitoring-alerts.sh` legt (idempotent)
  Cloud-Monitoring-Policies für 5xx-Rate, Latenz und `database: down` an.

### Backup & Wiederherstellung

- **Datenbank (Supabase):** Backups in der Supabase-Konsole unter
  *Database → Backups* prüfen; für geringen Datenverlust **PITR** (Point-in-Time
  Recovery, kostenpflichtiges Add-on) aktivieren. Zielwerte festhalten: **RPO**
  (max. akzeptabler Datenverlust) und **RTO** (max. Ausfallzeit).
- **Storage-Bucket (`fotos`):** Supabase Storage versioniert nicht automatisch.
  Ein regelmäßiger Export (über die Storage-API) oder eine Bucket-Replikation
  sichert die Anlagen-/Komponentenfotos.
- **Wiederherstellung (einmal als Übung durchführen):**
  1. In Supabase den Restore auf den gewünschten Zeitpunkt starten.
  2. Das Secret `supabase-database-url` (bzw. `DATABASE_URL`) auf die
     wiederhergestellte Instanz zeigen lassen und die API neu ausrollen.
  3. Prüfen: `GET /health` → `database: up`; Smoke-Test (Login, Stammdaten).
- **Fehlgeschlagene Migration:** Job-Log prüfen, dann die `down()`-Funktion der
  Migration oder die vorherige Cloud-Run-Revision ausführen (siehe oben).

### Datenschutz & Datenhaltung

- **Fotos:** Beim Upload werden Metadaten (EXIF/GPS) serverseitig entfernt
  (`backend/src/lib/bild-metadaten.ts`, JPEG/PNG/WebP); HEIC wird unverändert
  gespeichert.
- **Append-only:** Wartungshistorie und Fotos sind unveränderlich (Trigger).
  Anlagen-/Komponentenfotos werden nur beim Ersetzen gelöscht; Komponenten per
  Soft-Delete (`geloescht_am`) markiert; Benutzer werden deaktiviert, nicht
  gelöscht.
- **Änderungslog:** `app.aenderungslog` wächst fortlaufend – bei Bedarf ältere
  Einträge (als Owner) archivieren/löschen.
- **Logs:** Aufbewahrung in Cloud Logging konfigurieren (Standard 30 Tage).

## Qualitätssicherung

```bash
# Flutter
dart format lib test
flutter analyze
flutter test

# Backend
cd backend
npm run typecheck
npm test                  # schnelle Unit-Tests ohne DB
npm run test:integration  # echte PostgreSQL-Tests (embedded)
npm run build
```

Die Integrationstests starten eine eigene PostgreSQL-Instanz auf Port `55432`,
wenden alle Migrationen an und prüfen Auth/RBAC, Statuswechsel, Historie,
Fotos sowie Sync inklusive Konflikten und Idempotenz.

Die GitHub-Actions-CI (`.github/workflows/ci.yml`) prüft bei Push auf
`master`/`main` und bei Pull Requests dasselbe: Flutter (Format, Analyse,
Tests) und Backend (Typecheck, Unit- und Integrationstests). Deployments löst
die CI nicht aus.

## Code-Generierung (Drift)

Nach Änderungen an `lib/core/database/app_database.dart`:

```bash
dart run build_runner build
```
