import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../core/database/database_provider.dart';
import '../services/sync_service.dart';
import 'kunden_provider.dart';
import 'sync_service_provider.dart';

/// Lokal gespeicherte Sync-Konflikte (zur manuellen Auflösung).
final syncKonflikteProvider =
    AsyncNotifierProvider<SyncKonflikteNotifier, List<SyncConflict>>(
      SyncKonflikteNotifier.new,
    );

class SyncKonflikteNotifier extends AsyncNotifier<List<SyncConflict>> {
  AppDatabase get _db => ref.read(appDatabaseProvider);

  @override
  Future<List<SyncConflict>> build() => _db.konflikteLaden();

  Future<void> aktualisieren() async {
    state = AsyncData(await _db.konflikteLaden());
  }

  /// Verwirft die lokale Änderung; der Serverstand wird übernommen.
  Future<Object?> serverUebernehmen(SyncConflict konflikt) async {
    await _db.konfliktLoeschen(konflikt.id);
    state = AsyncData(await _db.konflikteLaden());
    await ref.read(kundenProvider.notifier).aktualisieren();
    return null;
  }

  /// Behält die lokale Änderung und sendet sie erneut mit der aktuellen
  /// Server-Revision (ggf. entsteht bei erneutem Konflikt ein neuer Eintrag).
  Future<Object?> lokalBehalten(SyncConflict konflikt) async {
    final lokal = _jsonMap(konflikt.localPayload);
    final server = _jsonMap(konflikt.serverPayload);
    final revision = server['revision'];

    await _db.konfliktLoeschen(konflikt.id);

    final ergebnis = await ref
        .read(syncServiceProvider)
        .ausfuehren(
          entity: konflikt.entity,
          operation: 'update',
          entityId: konflikt.entityId,
          baseRevision: revision is int ? revision : null,
          payload: lokal,
        );

    state = AsyncData(await _db.konflikteLaden());

    if (ergebnis.status == SyncStatus.rejected) {
      return ergebnis.message ?? 'Lokale Änderung abgelehnt';
    }

    await ref.read(kundenProvider.notifier).aktualisieren();
    return null;
  }
}

Map<String, dynamic> _jsonMap(String wert) {
  final daten = jsonDecode(wert);
  return daten is Map<String, dynamic> ? daten : const {};
}
