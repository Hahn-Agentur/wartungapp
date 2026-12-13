import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/core/database/app_database.dart';
import 'package:wartungs_app/core/database/database_provider.dart';
import 'package:wartungs_app/providers/auth_provider.dart';
import 'package:wartungs_app/providers/bericht_provider.dart';
import 'package:wartungs_app/services/api_client.dart';

import '../helpers/fake_api_client.dart';

class _OfflineApiClient extends FakeApiClient {
  @override
  Future<List<Map<String, dynamic>>> getJsonListe(String pfad) async {
    if (pfad.startsWith('/api/berichte')) {
      throw const ApiException(0, 'offline');
    }
    return super.getJsonListe(pfad);
  }
}

void main() {
  late AppDatabase datenbank;

  setUp(() {
    datenbank = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await datenbank.close();
  });

  ProviderContainer containerMit(FakeApiClient api) {
    return ProviderContainer.test(
      overrides: [
        apiClientProvider.overrideWithValue(api),
        aktuellerBenutzerProvider.overrideWithValue(testBenutzer),
        appDatabaseProvider.overrideWithValue(datenbank),
      ],
    );
  }

  void seed(
    FakeApiClient api, {
    required String id,
    String kundeId = 'kunde-1',
    required DateTime erstelltAm,
  }) {
    api.seedBericht({
      'id': id,
      'kundeId': kundeId,
      'kundeName': 'Kunde $kundeId',
      'bereichName': 'Halle',
      'kundeNummer': 'K-1',
      'erstelltAm': erstelltAm.toUtc().toIso8601String(),
      'daten': const {'anlagen': <Object>[]},
    });
  }

  test('lädt Berichte vom Server und schreibt den lokalen Cache', () async {
    final api = FakeApiClient();
    seed(api, id: 'bericht-1', erstelltAm: DateTime(2026, 1, 1));

    final container = containerMit(api);
    final berichte = await container.read(
      berichteProvider(const BerichtFilter()).future,
    );

    expect(berichte, hasLength(1));
    expect(berichte.single.id, 'bericht-1');
    expect(berichte.single.kundeId, 'kunde-1');

    final zeilen = await datenbank.berichteLaden();
    expect(zeilen, hasLength(1));
    expect(zeilen.single.serverId, 'bericht-1');
  });

  test('filtert nach Kunde und Erstellmonat', () async {
    final api = FakeApiClient();
    seed(
      api,
      id: 'dezmatch',
      kundeId: 'kunde-1',
      erstelltAm: DateTime(2026, 12, 5),
    );
    seed(
      api,
      id: 'andererKunde',
      kundeId: 'kunde-2',
      erstelltAm: DateTime(2026, 12, 6),
    );
    seed(
      api,
      id: 'andererMonat',
      kundeId: 'kunde-1',
      erstelltAm: DateTime(2026, 11, 5),
    );

    final container = containerMit(api);
    final berichte = await container.read(
      berichteProvider(const BerichtFilter(kundeId: 'kunde-1', monat: null))
          .future,
    );
    expect(
      berichte.map((b) => b.id),
      containsAll(['dezmatch', 'andererMonat']),
    );
    expect(berichte.map((b) => b.id), isNot(contains('andererKunde')));

    final gefiltert = await container.read(
      berichteProvider(
        BerichtFilter(kundeId: 'kunde-1', monat: DateTime(2026, 12)),
      ).future,
    );
    expect(gefiltert, hasLength(1));
    expect(gefiltert.single.id, 'dezmatch');
  });

  test('greift bei Netzfehlern auf den lokalen Cache zurück', () async {
    await datenbank.berichtSpeichern(
      BerichteCompanion.insert(
        serverId: const Value('bericht-1'),
        kundeId: const Value('kunde-1'),
        kundeName: 'Cache GmbH',
        bereichName: 'Lager',
        erstelltAm: DateTime(2026, 1, 1),
        daten: '{}',
      ),
    );

    final container = containerMit(_OfflineApiClient());
    final berichte = await container.read(
      berichteProvider(const BerichtFilter()).future,
    );

    expect(berichte, hasLength(1));
    expect(berichte.single.kundeName, 'Cache GmbH');
    expect(berichte.single.id, 'bericht-1');
  });

  test('lädt den vollständigen Bericht über den Detail-Provider', () async {
    final api = FakeApiClient();
    api.seedBericht({
      'id': 'bericht-1',
      'kundeId': 'kunde-1',
      'kundeName': 'Muster GmbH',
      'bereichName': 'Halle',
      'kundeNummer': 'K-7',
      'erstelltAm': DateTime(2026, 1, 1).toUtc().toIso8601String(),
      'daten': const {'kundeNummer': 'K-7', 'anlagen': <Object>[]},
    });

    final container = containerMit(api);
    final bericht = await container.read(
      berichtDetailProvider('bericht-1').future,
    );

    expect(bericht.kundeName, 'Muster GmbH');
    expect(bericht.kundeNummer, 'K-7');
  });
}
