import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

part 'app_database.g.dart';

/// Schlüssel/Wert-Ablage für lokale Metadaten (z. B. Geräte-ID).
class LocalMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// Noch nicht synchronisierte Änderungen (Offline-Outbox).
class OutboxEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get clientOpId => text().unique()();
  TextColumn get entity => text()();
  TextColumn get entityId => text()();
  TextColumn get operation => text()();
  IntColumn get baseRevision => integer().withDefault(const Constant(0))();
  TextColumn get payload => text()();
  DateTimeColumn get createdAt => dateTime()();
}

/// Sync-Konflikte zur manuellen Auflösung.
class SyncConflicts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get entity => text()();
  TextColumn get entityId => text()();
  TextColumn get localPayload => text()();
  TextColumn get serverPayload => text()();
  DateTimeColumn get createdAt => dateTime()();
}

/// Lokal gespeicherte Wartungsberichte (Snapshot als JSON).
@DataClassName('BerichtZeile')
class Berichte extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Server-UUID des Berichts (Cache-Schlüssel beim Synchronisieren).
  TextColumn get serverId => text().nullable()();

  /// Server-ID des Kunden (für Suche/Filter).
  TextColumn get kundeId => text().nullable()();
  TextColumn get kundeName => text()();
  TextColumn get bereichName => text()();
  DateTimeColumn get zeitraumVon => dateTime().nullable()();
  DateTimeColumn get zeitraumBis => dateTime().nullable()();
  DateTimeColumn get erstelltAm => dateTime()();
  TextColumn get daten => text()();
}

/// Lokal gespeicherte Komponenten-Fotoanhänge.
@DataClassName('KomponentenFotoZeile')
class KomponentenFotos extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get komponenteId => text()();
  TextColumn get serverFotoId => text().nullable()();
  TextColumn get clientFotoId => text().nullable()();
  TextColumn get pfad => text()();
  TextColumn get beschreibung => text()();
  TextColumn get mimeTyp => text()();
  DateTimeColumn get aufgenommenAm => dateTime()();

  /// Markiert ein gelöschtes Foto als Tombstone, damit ein vom Server
  /// nachgeladenes Foto nicht erneut erscheint.
  BoolColumn get geloescht => boolean().withDefault(const Constant(false))();
}

@DriftDatabase(
  tables: [LocalMeta, OutboxEntries, SyncConflicts, Berichte, KomponentenFotos],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Für Tests: `AppDatabase.forTesting(NativeDatabase.memory())`.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => migrator.createAll(),
    onUpgrade: (migrator, from, to) async {
      if (from < 2) {
        await migrator.createTable(berichte);
      }
      if (from < 3) {
        await migrator.createTable(komponentenFotos);
      }
      if (from < 4) {
        await migrator.addColumn(
          komponentenFotos,
          komponentenFotos.clientFotoId,
        );
      }
      if (from < 5) {
        await migrator.addColumn(komponentenFotos, komponentenFotos.geloescht);
      }
      if (from < 6) {
        await migrator.addColumn(berichte, berichte.serverId);
      }
      if (from < 7) {
        await migrator.addColumn(berichte, berichte.kundeId);
      }
    },
  );

  Future<List<KomponentenFotoZeile>> komponentenFotosLaden() {
    return (select(
      komponentenFotos,
    )..orderBy([(t) => OrderingTerm.asc(t.aufgenommenAm)])).get();
  }

  /// Lokale Zeile zu einer stabilen Server-Foto-ID.
  Future<KomponentenFotoZeile?> komponentenFotoNachServerId(
    String serverFotoId,
  ) {
    return (select(
      komponentenFotos,
    )..where((t) => t.serverFotoId.equals(serverFotoId))).getSingleOrNull();
  }

  /// Lokale Zeile zu einer stabilen Client-Foto-ID.
  Future<KomponentenFotoZeile?> komponentenFotoNachClientId(
    String clientFotoId,
  ) {
    return (select(
      komponentenFotos,
    )..where((t) => t.clientFotoId.equals(clientFotoId))).getSingleOrNull();
  }

  Future<int> komponentenFotoSpeichern(KomponentenFotosCompanion eintrag) {
    return into(komponentenFotos).insert(eintrag);
  }

  Future<void> komponentenFotoAktualisieren(
    int id, {
    required String beschreibung,
  }) {
    return (update(komponentenFotos)..where((t) => t.id.equals(id))).write(
      KomponentenFotosCompanion(beschreibung: Value(beschreibung)),
    );
  }

  Future<void> komponentenFotoServerIdSetzen(int id, String serverFotoId) {
    return (update(komponentenFotos)..where((t) => t.id.equals(id))).write(
      KomponentenFotosCompanion(serverFotoId: Value(serverFotoId)),
    );
  }

  Future<void> komponentenFotoPfadSetzen(int id, String pfad) {
    return (update(komponentenFotos)..where((t) => t.id.equals(id))).write(
      KomponentenFotosCompanion(pfad: Value(pfad)),
    );
  }

  Future<void> komponentenFotoAlsGeloeschtMarkieren(int id) {
    return (update(komponentenFotos)..where((t) => t.id.equals(id))).write(
      const KomponentenFotosCompanion(geloescht: Value(true)),
    );
  }

  Future<void> komponentenFotoLoeschen(int id) {
    return (delete(komponentenFotos)..where((t) => t.id.equals(id))).go();
  }

  Future<List<KomponentenFotoZeile>> komponentenFotosFuerKomponente(
    String komponenteId,
  ) {
    return (select(
      komponentenFotos,
    )..where((t) => t.komponenteId.equals(komponenteId))).get();
  }

  Future<void> komponentenFotosFuerKomponenteLoeschen(String komponenteId) {
    return (delete(
      komponentenFotos,
    )..where((t) => t.komponenteId.equals(komponenteId))).go();
  }

  Future<List<BerichtZeile>> berichteLaden() {
    return (select(
      berichte,
    )..orderBy([(t) => OrderingTerm.desc(t.erstelltAm)])).get();
  }

  Future<int> berichtSpeichern(BerichteCompanion eintrag) {
    return into(berichte).insert(eintrag);
  }

  /// Ersetzt den lokalen Bericht-Cache vollständig durch den Server-Stand.
  Future<void> berichteCacheErsetzen(List<BerichteCompanion> eintraege) {
    return transaction(() async {
      await delete(berichte).go();

      for (final eintrag in eintraege) {
        await into(berichte).insert(eintrag);
      }
    });
  }

  Future<void> berichtLoeschen(int id) {
    return (delete(berichte)..where((t) => t.id.equals(id))).go();
  }

  static const _anlagenFotoPraefix = 'anlagenfoto:';

  /// Liefert alle lokal gespeicherten Anlagenfoto-Pfade, indiziert nach
  /// Anlagen-ID.
  Future<Map<String, String>> anlagenFotosLaden() async {
    final zeilen = await (select(
      localMeta,
    )..where((t) => t.key.like('$_anlagenFotoPraefix%'))).get();

    return {
      for (final zeile in zeilen)
        zeile.key.substring(_anlagenFotoPraefix.length): zeile.value,
    };
  }

  Future<String?> anlagenFotoPfad(String anlagenId) async {
    final zeile =
        await (select(localMeta)
              ..where((t) => t.key.equals('$_anlagenFotoPraefix$anlagenId')))
            .getSingleOrNull();

    return zeile?.value;
  }

  Future<void> anlagenFotoSpeichern(String anlagenId, String pfad) async {
    await into(localMeta).insertOnConflictUpdate(
      LocalMetaCompanion.insert(
        key: '$_anlagenFotoPraefix$anlagenId',
        value: pfad,
      ),
    );
  }

  Future<void> anlagenFotoLoeschen(String anlagenId) async {
    await (delete(
      localMeta,
    )..where((t) => t.key.equals('$_anlagenFotoPraefix$anlagenId'))).go();
  }

  static const _anlagenFotoPendingPraefix = 'anlagenfoto_pending:';

  /// Ob ein lokal gesetztes Anlagenfoto noch zum Server hochgeladen werden muss.
  Future<bool> anlagenFotoIstPending(String anlagenId) async {
    final wert = await metaLesen('$_anlagenFotoPendingPraefix$anlagenId');
    return wert == '1';
  }

  Future<void> anlagenFotoPendingSetzen(String anlagenId, bool pending) async {
    final schluessel = '$_anlagenFotoPendingPraefix$anlagenId';

    if (pending) {
      await metaSchreiben(schluessel, '1');
    } else {
      await (delete(localMeta)..where((t) => t.key.equals(schluessel))).go();
    }
  }

  /// Liest einen lokalen Meta-Wert (z. B. eine Einstellung).
  Future<String?> metaLesen(String schluessel) async {
    final zeile = await (select(
      localMeta,
    )..where((t) => t.key.equals(schluessel))).getSingleOrNull();

    return zeile?.value;
  }

  /// Schreibt einen lokalen Meta-Wert (legt ihn an oder aktualisiert ihn).
  Future<void> metaSchreiben(String schluessel, String wert) async {
    await into(localMeta).insertOnConflictUpdate(
      LocalMetaCompanion.insert(key: schluessel, value: wert),
    );
  }

  Future<String> geraeteId() async {
    const schluessel = 'geraete_id';
    final vorhanden = await (select(
      localMeta,
    )..where((t) => t.key.equals(schluessel))).getSingleOrNull();

    if (vorhanden != null) return vorhanden.value;

    final neueId = const Uuid().v4();
    await into(localMeta)
        .insert(LocalMetaCompanion.insert(key: schluessel, value: neueId));

    return neueId;
  }

  // ----------------------------------------------------------
  // SYNC-CACHE (Snapshot + Cursor)
  // ----------------------------------------------------------

  static const _syncSnapshotKey = 'sync_snapshot';
  static const _syncCursorKey = 'sync_cursor';

  Future<String?> syncSnapshotLesen() => metaLesen(_syncSnapshotKey);

  Future<void> syncSnapshotSchreiben(String json) =>
      metaSchreiben(_syncSnapshotKey, json);

  Future<int?> syncCursorLesen() async {
    final wert = await metaLesen(_syncCursorKey);
    return wert == null ? null : int.tryParse(wert);
  }

  Future<void> syncCursorSchreiben(int cursor) =>
      metaSchreiben(_syncCursorKey, '$cursor');

  // ----------------------------------------------------------
  // OUTBOX (ausstehende Änderungen)
  // ----------------------------------------------------------

  Future<int> outboxHinzufuegen(OutboxEntriesCompanion eintrag) {
    return into(outboxEntries).insert(eintrag);
  }

  Future<List<OutboxEntry>> outboxLaden() {
    return (select(
      outboxEntries,
    )..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
  }

  Future<void> outboxLoeschen(int id) {
    return (delete(outboxEntries)..where((t) => t.id.equals(id))).go();
  }

  Future<int> outboxAnzahl() async {
    final anzahl = outboxEntries.id.count();
    final abfrage = selectOnly(outboxEntries)..addColumns([anzahl]);
    final zeile = await abfrage.getSingle();
    return zeile.read(anzahl) ?? 0;
  }

  // ----------------------------------------------------------
  // SYNC-KONFLIKTE
  // ----------------------------------------------------------

  Future<int> konfliktHinzufuegen(SyncConflictsCompanion eintrag) {
    return into(syncConflicts).insert(eintrag);
  }

  Future<List<SyncConflict>> konflikteLaden() {
    return (select(
      syncConflicts,
    )..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).get();
  }

  Future<int> konfliktAnzahl() async {
    final anzahl = syncConflicts.id.count();
    final abfrage = selectOnly(syncConflicts)..addColumns([anzahl]);
    final zeile = await abfrage.getSingle();
    return zeile.read(anzahl) ?? 0;
  }

  Future<void> konfliktLoeschen(int id) {
    return (delete(syncConflicts)..where((t) => t.id.equals(id))).go();
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final verzeichnis = await getApplicationDocumentsDirectory();
    final datei = File(p.join(verzeichnis.path, 'wartungs_app.sqlite'));

    return NativeDatabase.createInBackground(datei);
  });
}
