import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/api_client.dart';
import '../services/sync_service.dart';
import 'kunden_provider.dart';
import 'sync_service_provider.dart';

class SyncStatusStand {
  const SyncStatusStand({
    this.offline = false,
    this.ausstehend = 0,
    this.konflikte = 0,
  });

  final bool offline;
  final int ausstehend;
  final int konflikte;

  bool get sauber => !offline && ausstehend == 0 && konflikte == 0;
}

/// Aktueller Sync-Status (offline / ausstehende Änderungen / Konflikte).
final syncStatusProvider =
    AsyncNotifierProvider<SyncStatusNotifier, SyncStatusStand>(
      SyncStatusNotifier.new,
    );

class SyncStatusNotifier extends AsyncNotifier<SyncStatusStand> {
  SyncService get _sync => ref.read(syncServiceProvider);

  @override
  Future<SyncStatusStand> build() async {
    return SyncStatusStand(
      ausstehend: await _sync.offeneAnzahl(),
      konflikte: await _sync.konfliktAnzahl(),
    );
  }

  Future<SyncStatusStand> _neuLaden({bool offline = false}) async {
    final stand = SyncStatusStand(
      offline: offline,
      ausstehend: await _sync.offeneAnzahl(),
      konflikte: await _sync.konfliktAnzahl(),
    );
    state = AsyncData(stand);
    return stand;
  }

  Future<void> aktualisieren() => _neuLaden();

  /// Schickt ausstehende Änderungen und lädt danach die Stammdaten neu.
  Future<SyncFlushErgebnis> synchronisieren() async {
    SyncFlushErgebnis ergebnis;

    try {
      ergebnis = await _sync.flushen();
    } on ApiException {
      await _neuLaden(offline: true);
      rethrow;
    }

    await _neuLaden(offline: ergebnis.offline);

    if (!ergebnis.offline && ergebnis.angewendet > 0) {
      await ref.read(kundenProvider.notifier).aktualisieren();
    }

    return ergebnis;
  }
}
