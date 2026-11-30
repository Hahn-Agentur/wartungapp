import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/core/database/app_database.dart';
import 'package:wartungs_app/core/database/database_provider.dart';
import 'package:wartungs_app/providers/anlagen_foto_provider.dart';
import 'package:wartungs_app/providers/auth_provider.dart';
import 'package:wartungs_app/providers/komponenten_foto_provider.dart';
import 'package:wartungs_app/providers/sync_konflikte_provider.dart';

import '../helpers/fake_anlagen_foto_service.dart';
import '../helpers/fake_api_client.dart';
import '../helpers/fake_komponenten_foto_service.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late ProviderContainer container;
  late AppDatabase datenbank;

  setUp(() {
    datenbank = AppDatabase.forTesting(NativeDatabase.memory());
    container = ProviderContainer.test(
      overrides: [
        apiClientProvider.overrideWithValue(FakeApiClient()),
        aktuellerBenutzerProvider.overrideWithValue(testBenutzer),
        anlagenFotoServiceProvider.overrideWithValue(FakeAnlagenFotoService()),
        appDatabaseProvider.overrideWithValue(datenbank),
        komponentenFotoServiceProvider.overrideWithValue(
          FakeKomponentenFotoService(),
        ),
      ],
    );
  });

  tearDown(() async {
    await datenbank.close();
  });

  Future<SyncConflict> konfliktAnlegen() async {
    final id = await datenbank.konfliktHinzufuegen(
      SyncConflictsCompanion.insert(
        entity: 'kunde',
        entityId: 'kunde-1',
        localPayload: '{"name":"Lokal"}',
        serverPayload: '{"id":"kunde-1","name":"Server","revision":3}',
        createdAt: DateTime(2026, 11, 30),
      ),
    );

    final konflikte = await datenbank.konflikteLaden();
    return konflikte.firstWhere((eintrag) => eintrag.id == id);
  }

  test('liefert gespeicherte Konflikte', () async {
    await konfliktAnlegen();

    final konflikte = await container.read(syncKonflikteProvider.future);

    expect(konflikte, hasLength(1));
    expect(konflikte.single.entity, 'kunde');
  });

  test('Server übernehmen entfernt den Konflikt', () async {
    final konflikt = await konfliktAnlegen();

    final fehler = await container
        .read(syncKonflikteProvider.notifier)
        .serverUebernehmen(konflikt);

    expect(fehler, isNull);
    expect(await datenbank.konfliktAnzahl(), 0);
  });

  test(
    'Lokal behalten entfernt den Konflikt nach erfolgreichem Push',
    () async {
      final konflikt = await konfliktAnlegen();

      final fehler = await container
          .read(syncKonflikteProvider.notifier)
          .lokalBehalten(konflikt);

      expect(fehler, isNull);
      expect(await datenbank.konfliktAnzahl(), 0);
    },
  );
}
