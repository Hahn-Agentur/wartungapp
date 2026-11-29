import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:uuid/uuid.dart';

import '../core/database/app_database.dart';
import 'api_client.dart';

/// Status einer einzelnen Sync-Operation.
enum SyncStatus { applied, conflict, rejected, queued }

class SyncErgebnis {
  const SyncErgebnis({required this.status, this.serverPayload, this.message});

  final SyncStatus status;

  /// Bei `applied`: Serverantwort. Bei `queued`/`conflict`: die (optimistisch
  /// zusammengeführte) lokale Nutzlast, damit die UI sofort etwas anzeigen kann.
  final Map<String, dynamic>? serverPayload;
  final String? message;
}

class SyncFlushErgebnis {
  const SyncFlushErgebnis({
    this.angewendet = 0,
    this.konflikte = 0,
    this.abgelehnt = 0,
    this.offline = false,
  });

  final int angewendet;
  final int konflikte;
  final int abgelehnt;
  final bool offline;
}

/// Führt Sync-Operationen aus: bevorzugt online über `/api/sync/push`,
/// bei Netzfehlern landen sie in der lokalen Outbox (`OutboxEntries`).
class SyncService {
  SyncService(this._db, this._api);

  final AppDatabase _db;
  final ApiClient _api;

  static const _uuid = Uuid();

  Future<int> offeneAnzahl() => _db.outboxAnzahl();

  Future<int> konfliktAnzahl() => _db.konfliktAnzahl();

  bool _istOffline(ApiException fehler) => fehler.statusCode == 0;

  /// Führt eine Operation aus: erst online pushen, bei Netzfehler merken.
  Future<SyncErgebnis> ausfuehren({
    required String entity,
    required String operation,
    String? entityId,
    int? baseRevision,
    Map<String, dynamic> payload = const {},
  }) async {
    final op = _SyncOperation(
      clientOpId: _uuid.v4(),
      entity: entity,
      entityId: entityId,
      operation: operation,
      baseRevision: baseRevision,
      payload: payload,
    );

    try {
      final ergebnisse = await _pushe([op]);

      if (ergebnisse != null && ergebnisse.isNotEmpty) {
        final ergebnis = ergebnisse.first;

        if (ergebnis.status == SyncStatus.conflict) {
          await _konfliktMerken(op, ergebnis.serverPayload);
        }

        if (ergebnis.status == SyncStatus.applied) {
          return ergebnis;
        }

        return SyncErgebnis(
          status: ergebnis.status,
          message: ergebnis.message,
          serverPayload: _optimistischeKopie(op),
        );
      }
    } on ApiException catch (fehler) {
      if (!_istOffline(fehler)) rethrow;
    }

    await _merken(op);
    return SyncErgebnis(
      status: SyncStatus.queued,
      serverPayload: _optimistischeKopie(op),
    );
  }

  /// Schickt alle ausstehenden Änderungen und räumt die Outbox.
  Future<SyncFlushErgebnis> flushen() async {
    final eintraege = await _db.outboxLaden();

    if (eintraege.isEmpty) return const SyncFlushErgebnis();

    final ops = [
      for (final eintrag in eintraege)
        _SyncOperation(
          clientOpId: eintrag.clientOpId,
          entity: eintrag.entity,
          entityId: eintrag.entityId.isEmpty ? null : eintrag.entityId,
          operation: eintrag.operation,
          baseRevision: eintrag.baseRevision > 0 ? eintrag.baseRevision : null,
          payload: _jsonMap(eintrag.payload),
        ),
    ];

    List<SyncErgebnis>? ergebnisse;

    try {
      ergebnisse = await _pushe(ops);
    } on ApiException catch (fehler) {
      if (_istOffline(fehler)) return const SyncFlushErgebnis(offline: true);
      rethrow;
    }

    if (ergebnisse == null) return const SyncFlushErgebnis(offline: true);

    var angewendet = 0;
    var konflikte = 0;
    var abgelehnt = 0;

    for (var i = 0; i < eintraege.length; i++) {
      final ergebnis = i < ergebnisse.length
          ? ergebnisse[i]
          : const SyncErgebnis(status: SyncStatus.rejected);

      switch (ergebnis.status) {
        case SyncStatus.applied:
          angewendet++;
        case SyncStatus.conflict:
          konflikte++;
          await _konfliktMerken(ops[i], ergebnis.serverPayload);
        case SyncStatus.rejected:
          abgelehnt++;
        case SyncStatus.queued:
          continue;
      }

      await _db.outboxLoeschen(eintraege[i].id);
    }

    return SyncFlushErgebnis(
      angewendet: angewendet,
      konflikte: konflikte,
      abgelehnt: abgelehnt,
    );
  }

  Future<List<SyncErgebnis>?> _pushe(List<_SyncOperation> ops) async {
    if (ops.isEmpty) return const [];

    final geraeteId = await _db.geraeteId();

    final antwort = await _api.postJson('/api/sync/push', {
      'deviceId': geraeteId,
      'operationen': [for (final op in ops) op.toJson()],
    });

    final roh = antwort['ergebnisse'];

    if (roh is! List) throw const ApiException(0, 'Ungültige Sync-Antwort');

    return [
      for (final eintrag in roh)
        if (eintrag is Map<String, dynamic>) _ergebnisAusApi(eintrag),
    ];
  }

  SyncErgebnis _ergebnisAusApi(Map<String, dynamic> eintrag) {
    final payload = eintrag['serverPayload'];
    final serverPayload = payload is Map<String, dynamic> ? payload : null;

    switch (eintrag['status']) {
      case 'applied':
        return SyncErgebnis(
          status: SyncStatus.applied,
          serverPayload: serverPayload,
        );
      case 'conflict':
        return SyncErgebnis(
          status: SyncStatus.conflict,
          serverPayload: serverPayload,
        );
      case 'rejected':
        final fehler = eintrag['error'];
        return SyncErgebnis(
          status: SyncStatus.rejected,
          message: fehler is String
              ? fehler
              : 'Operation abgelehnt (§Rechte/Validierung)',
        );
      default:
        return const SyncErgebnis(
          status: SyncStatus.rejected,
          message: 'Unbekannter Sync-Status',
        );
    }
  }

  /// Für die optimistische Anzeige: Nutzlast + id + revision.
  Map<String, dynamic> _optimistischeKopie(_SyncOperation op) {
    return {
      ...op.payload,
      if (op.entityId != null) 'id': op.entityId,
      'revision': op.baseRevision == null ? 1 : op.baseRevision! + 1,
    };
  }

  Future<void> _merken(_SyncOperation op) {
    return _db.outboxHinzufuegen(
      OutboxEntriesCompanion.insert(
        clientOpId: op.clientOpId,
        entity: op.entity,
        entityId: op.entityId ?? '',
        operation: op.operation,
        baseRevision: Value(op.baseRevision ?? 0),
        payload: jsonEncode(op.payload),
        createdAt: DateTime.now(),
      ),
    );
  }

  Future<void> _konfliktMerken(
    _SyncOperation op,
    Map<String, dynamic>? serverPayload,
  ) {
    return _db.konfliktHinzufuegen(
      SyncConflictsCompanion.insert(
        entity: op.entity,
        entityId: op.entityId ?? '',
        localPayload: jsonEncode(op.payload),
        serverPayload: jsonEncode(serverPayload ?? const {}),
        createdAt: DateTime.now(),
      ),
    );
  }

  Map<String, dynamic> _jsonMap(String wert) {
    final daten = jsonDecode(wert);
    return daten is Map<String, dynamic> ? daten : const {};
  }
}

class _SyncOperation {
  const _SyncOperation({
    required this.clientOpId,
    required this.entity,
    this.entityId,
    required this.operation,
    this.baseRevision,
    this.payload = const {},
  });

  final String clientOpId;
  final String entity;
  final String? entityId;
  final String operation;
  final int? baseRevision;
  final Map<String, dynamic> payload;

  Map<String, dynamic> toJson() {
    return {
      'clientOpId': clientOpId,
      'entity': entity,
      if (entityId != null) 'entityId': entityId,
      'operation': operation,
      if (baseRevision != null) 'baseRevision': baseRevision,
      'payload': payload,
    };
  }
}
