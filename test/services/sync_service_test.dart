import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/core/database/app_database.dart';
import 'package:wartungs_app/services/api_client.dart';
import 'package:wartungs_app/services/sync_service.dart';

import '../helpers/fake_api_client.dart';

class _SyncApi extends FakeApiClient {
  bool offline = false;
  bool konflikt = false;

  @override
  Future<Map<String, dynamic>> postJson(
    String pfad,
    Map<String, dynamic> koerper,
  ) async {
    if (pfad == '/api/sync/push') {
      if (offline) throw const ApiException(0, 'offline');

      if (konflikt) {
        final ops = koerper['operationen'];
        final liste = ops is List ? ops : const [];

        return {
          'ergebnisse': [
            for (final op in liste)
              if (op is Map)
                {
                  'clientOpId': op['clientOpId'],
                  'status': 'conflict',
                  'serverPayload': {'id': op['entityId']},
                },
          ],
        };
      }
    }

    return super.postJson(pfad, koerper);
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('merkt Operationen offline und schickt sie beim Flush', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    final api = _SyncApi();
    final sync = SyncService(db, api);

    api.offline = true;

    final ergebnis = await sync.ausfuehren(
      entity: 'kunde',
      operation: 'create',
      entityId: 'k-1',
      payload: {'name': 'Neu'},
    );

    expect(ergebnis.status, SyncStatus.queued);
    expect(ergebnis.serverPayload?['id'], 'k-1');
    expect(await sync.offeneAnzahl(), 1);

    api.offline = false;

    final flush = await sync.flushen();

    expect(flush.angewendet, 1);
    expect(flush.offline, isFalse);
    expect(await sync.offeneAnzahl(), 0);
  });

  test('speichert Revisionskonflikte und leert die Outbox', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    final api = _SyncApi()..konflikt = true;
    final sync = SyncService(db, api);

    final ergebnis = await sync.ausfuehren(
      entity: 'kunde',
      operation: 'update',
      entityId: 'k-1',
      baseRevision: 1,
      payload: {'name': 'X'},
    );

    expect(ergebnis.status, SyncStatus.conflict);
    expect(await sync.offeneAnzahl(), 0);
    expect(await sync.konfliktAnzahl(), 1);
  });

  test('Snapshot-Cache und Cursor werden gespeichert', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    expect(await db.syncSnapshotLesen(), isNull);
    expect(await db.syncCursorLesen(), isNull);

    await db.syncSnapshotSchreiben('{"kunden":[]}');
    await db.syncCursorSchreiben(42);

    expect(await db.syncSnapshotLesen(), '{"kunden":[]}');
    expect(await db.syncCursorLesen(), 42);
  });
}
