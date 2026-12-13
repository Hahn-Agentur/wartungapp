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
    if (pfad == '/api/berichte') {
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

  test('lädt Berichte vom Server und schreibt den lokalen Cache', () async {
    final api = FakeApiClient();
    api.seedBericht({
      'id': 'bericht-1',
      'kundeName': 'Server GmbH',
      'bereichName': 'Halle',
      'kundeNummer': 'K-1',
      'erstelltAm': '2026-01-01T00:00:00.000Z',
      'daten': const {'anlagen': <Object>[]},
    });

    final container = containerMit(api);
    final berichte = await container.read(berichteProvider.future);

    expect(berichte, hasLength(1));
    expect(berichte.single.kundeName, 'Server GmbH');
    expect(berichte.single.id, 'bericht-1');

    final zeilen = await datenbank.berichteLaden();
    expect(zeilen, hasLength(1));
    expect(zeilen.single.serverId, 'bericht-1');
  });

  test('greift bei Netzfehlern auf den lokalen Cache zurück', () async {
    await datenbank.berichtSpeichern(
      BerichteCompanion.insert(
        serverId: const Value('bericht-1'),
        kundeName: 'Cache GmbH',
        bereichName: 'Lager',
        erstelltAm: DateTime(2026, 1, 1),
        daten: '{}',
      ),
    );

    final container = containerMit(_OfflineApiClient());
    final berichte = await container.read(berichteProvider.future);

    expect(berichte, hasLength(1));
    expect(berichte.single.kundeName, 'Cache GmbH');
    expect(berichte.single.id, 'bericht-1');
  });
}
