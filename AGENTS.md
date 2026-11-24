# Flutter, Dart & Riverpod Projektregeln (wartungs_app)

## Stack & Architektur
- Framework: Flutter (aktuelles stabiles SDK), Sprache: Dart (strikte Null Safety).
- State Management: **Riverpod** (`flutter_riverpod` / `hooks_riverpod`).
- Trenne konsequent:
  - UI (`widgets/`, `screens/`): Nur Darstellung und User-Interaktion, keine direkte API-/DB-Logik.
  - State & Business-Logik (`providers/`, `controllers/`): Riverpod Provider / Notifier.
  - Datenmodelle & Repositories (`models/`, `repositories/`, `services/`).

## Riverpod Best Practices
- Bevorzuge modernere Riverpod-Patterns (`Notifier` / `AsyncNotifier` bzw. `@riverpod` mit Code-Generierung) gegenüber veralteten `StateProvider` oder `ChangeNotifierProvider`.
- Nutze `ConsumerWidget` oder `ConsumerStatefulWidget` statt `StatefulWidget` + `setState` für geteilten oder asynchronen App-State (`setState` nur für rein lokalen, flüchtigen UI-State wie Fokus oder Animationen).
- Verwende `ref.watch(...)` ausschließlich in `build()`-Methoden und niemals innerhalb von Event-Handlern (`onPressed`, `onTap`) – dort immer `ref.read(...)` nutzen.
- Nutze `ref.listen(...)` für Side-Effects (z. B. `SnackBar`, Dialoge, Navigation bei Fehlern oder Erfolgszuständen).
- Behandle `AsyncValue` immer vollständig über `.when(data: ..., loading: ..., error: ...)` inklusive sinnvoller Lade- und Fehlerzustände.
- Wenn `@riverpod` / `freezed` / `json_serializable` im Projekt genutzt wird, führe nach Modell- oder Provider-Änderungen `dart run build_runner build` aus.

## Code-Qualität & Linting
- Halte dich strikt an `analysis_options.yaml` (`flutter_lints` / `riverpod_lint`).
- Nutze `const`-Konstruktoren und `final`-Felder überall, wo möglich.
- Vermeide `dynamic` und unsichere Type-Casts (`as`).
- Formatiere geänderten Code mit `dart format .` und prüfe mit `flutter analyze`.

## Workflow & Sicherheit
- Ändere ohne Rückfrage keine nativen Ordner (`android/`, `ios/`, `linux/`, `web/`) oder `pubspec.yaml`.
- Füge neue Pakete nur nach Absprache und bevorzugt per `flutter pub add <paket>` hinzu.
- Ergänze bei neuer Provider- oder Repository-Logik Unit-Tests unter `test/` (mit `ProviderContainer` zum Testen von Providern).

## Projekt-Ist-Zustand
- Commands: `flutter analyze`, `flutter test`; einzelne Datei `flutter test test/providers/kunden_provider_test.dart`; einzelner Test `flutter test --plain-name "<Name>"`; nach Drift-Änderungen `dart run build_runner build`.
- Layout: `lib/models/` (immutable Modelle mit Server-ID und `revision`, `copyWith`), `lib/services/api_client.dart` (HTTP, Token-Refresh, Secure Storage), `lib/services/master_data_mapper.dart` (API-JSON ↔ Modelle), `lib/providers/` (`AuthNotifier`, `KundenNotifier` als `AsyncNotifier`), `lib/screens/`, `lib/widgets/` (inkl. `widgets/dialogs/`), `lib/core/database/` (Drift für den kommenden Offline-Modus).
- App-Backend: `AuthGate` in `lib/main.dart` zeigt Login oder `Hauptseite`. Tokens liegen in `flutter_secure_storage`; `ApiClient` erneuert abgelaufene Access-Tokens über den Refresh-Token. `kundenProvider` lädt `/api/sync/snapshot` und schreibt Änderungen direkt über die REST-API. Aktuell angemeldeter Benutzer: `aktuellerBenutzerProvider`.
- API-URL: `--dart-define=API_BASE_URL=...`; Standard ist `http://10.0.2.2:3000` (Android-Emulator). Klartext-HTTP nur im Debug-Manifest erlaubt, Release braucht HTTPS. `ApiClient` hat 10 s Timeout, übersetzt Netzwerkfehler in verständliche `ApiException`s und bietet `gesundheitPruefen()` für den Login-Test.
- Rollen: Admin darf alles; Techniker darf Komponenten anlegen und bearbeiten, den Status ändern (mit Historie) und nur selbst angelegte Komponenten löschen. Stammdaten/Pläne und Löschen fremder Komponenten bleiben Admin. Die Durchsetzung erfolgt zusätzlich serverseitig.
- Offline/Sync ist noch nicht umgesetzt: Stammdaten kommen live aus der API, das Anlagenfoto bleibt vorerst lokal, Drift ist vorbereitet.
- Code-Generierung: Drift nutzt `build_runner` (`lib/core/database/app_database.g.dart` ist generiert, nicht manuell bearbeiten). Kein `@riverpod`/`freezed`/`json_serializable` im Einsatz; Provider werden manuell registriert.
- Android-only: `ios/`, `web/`, `linux/`, `macos/`, `windows/` wurden entfernt. Nicht neu anlegen; App ist für Tablets (`minSdk = 24`). Orientierung: Standard ist freie Drehung, nur der Anlagenplan-Editor erzwingt Querformat (`lib/core/orientation.dart`, `SystemChrome` in `initState`/`dispose`). Kein `screenOrientation`-Lock im Manifest mehr; stattdessen das Android-16-Opt-out `PROPERTY_COMPAT_ALLOW_RESTRICTED_RESIZABILITY` (sonst ignoriert Android 16 mit `targetSdk 36` Orientierungswünsche auf großen Displays).
- Backend: `backend/` (Node >= 22, Express 5 + TypeScript, PostgreSQL, Zod, JWT). Befehle: `npm run db:start`, `npm run migrate`, `npm run db:seed`, `npm run dev`, `npm run typecheck`, `npm test`, `npm run test:integration`, `npm run build`. Env über `backend/.env` (Vorlage: `.env.example`); in Produktion muss `JWT_SECRET` gesetzt sein. Lokal ohne Docker: `embedded-postgres` (Daten in `backend/.pgdata`, gitignored); alternativ `docker compose up --build`. Healthcheck `GET /health`.
- Backend-Schema: alle Tabellen im privaten Schema `app` (nicht `public`), Migrationen unter `backend/migrations/` mit `node-pg-migrate`. Historie und Fotos sind per Trigger unveränderlich (append-only). Stammdaten/Pläne schreibt nur `admin`; `techniker` darf Komponenten anlegen/bearbeiten, den Status über den Maintenance-Endpunkt ändern (append-only Historie), Bemerkungen/Fotos hinzufügen und lesen sowie eigene Komponenten löschen (`app.komponenten.erstellt_von`).
- API-Module: `src/modules/auth.ts` (Login, Refresh-Rotation, Benutzerverwaltung), `master-data.ts` (generische CRUD-Ressourcen), `maintenance.ts` (Statuswechsel, Historie, Fotos), `sync.ts` (Snapshot, Changes-Cursor, idempotenter Push via `clientOpId`, `baseRevision`-Konflikte). Auth-Middleware lädt den Benutzer bei jeder Anfrage neu (Deaktivierung wirkt sofort).
- Sync-Design: UUIDs vom Client, `revision` pro Datensatz, Soft-Delete (`geloescht_am`), `app.aenderungslog` mit `bigserial` als Cursor, `app.verarbeitete_operationen` für Idempotenz. Kein Supabase-SDK; Supabase ist nur gehostetes PostgreSQL (`DATABASE_SSL=true`, Data API abschalten).
- Tests Backend: `test/*.test.ts` (schnell, Fake-DB), `test/integration/*.integration.ts` (embedded PostgreSQL auf Port `55432`, Migrationen, Auth/RBAC, Historie, Fotos, Sync).

- Import-Stil: alle Dateien nutzen `package:material_ui/material_ui.dart` (Flutter-Version deprecatet `flutter/material.dart`); dabei bleiben.
- Navigation: Detail-Screens erhalten Indizes (`kundenIndex`/`bereichIndex`/`anlagenIndex`) und lesen den aktuellen Stand über `ref.watch(kundenProvider)`. Keine Modell-Objekte durch Routen reichen – die wären nach Updates veraltet.
- `Hauptseite` nutzt `IndexedStack`, damit der State beim Tab-Wechsel erhalten bleibt.
- Stammdaten werden über `kundenProvider` (API) geladen und direkt geschrieben; keine In-Memory-Seed-Daten mehr. Detail-Screens lesen den aktuellen Stand über `ref.watch(kundenProvider)` (AsyncValue).
- `image_picker`: iOS-`Info.plist` hat noch keine `NSCameraUsageDescription`/`NSPhotoLibraryUsageDescription`; `PlatformException` wird im UI abgefangen. `dart:io`/`Image.file` bedeutet: Web-Target wird nicht unterstützt.
- Tests: `test/providers/kunden_provider_test.dart` (Provider-Container mit `FakeApiClient`), `test/widget_test.dart` (Login- und Dashboard-Smoke-Test), `test/core/app_database_test.dart` (Drift).
