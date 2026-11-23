import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../models/plan_element.dart';
import 'api_client.dart';
import 'plan_mapper.dart';

class PlanSpeichernErgebnis {
  const PlanSpeichernErgebnis({
    required this.elemente,
    required this.original,
    this.konflikte = const [],
  });

  final List<PlanElement> elemente;
  final List<PlanElement> original;
  final List<String> konflikte;

  bool get erfolgreich => konflikte.isEmpty;
}

class PlanEditorService {
  PlanEditorService(this._api);

  final ApiClient _api;

  Future<PlanSpeichernErgebnis> speichern({
    required String planId,
    required List<PlanElement> original,
    required List<PlanElement> aktuell,
  }) async {
    final originalProLokalId = {
      for (final element in original) element.lokalId: element,
    };
    final aktuellProLokalId = {
      for (final element in aktuell) element.lokalId: element,
    };

    final operationen = <Map<String, dynamic>>[];
    final zuordnung = <String, _Operation>{};

    for (final element in aktuell) {
      final alt = originalProLokalId[element.lokalId];

      if (alt == null) {
        final opId = 'create-${element.lokalId}';
        zuordnung[opId] = _Operation(lokalId: element.lokalId, art: 'create');
        operationen.add({
          'clientOpId': opId,
          'entity': 'plan_element',
          'operation': 'create',
          'payload': planElementZuApi(element.copyWith(planId: planId)),
        });
      } else if (_geaendert(alt, element)) {
        final elementId = element.id;

        if (elementId == null) continue;

        final opId = const Uuid().v4();
        zuordnung[opId] = _Operation(lokalId: element.lokalId, art: 'update');
        operationen.add({
          'clientOpId': opId,
          'entity': 'plan_element',
          'operation': 'update',
          'entityId': elementId,
          'baseRevision': alt.revision,
          'payload': planElementZuApi(element),
        });
      }
    }

    for (final alt in original) {
      if (aktuellProLokalId.containsKey(alt.lokalId)) continue;

      final elementId = alt.id;

      if (elementId == null) continue;

      final opId = const Uuid().v4();
      zuordnung[opId] = _Operation(lokalId: alt.lokalId, art: 'delete');
      operationen.add({
        'clientOpId': opId,
        'entity': 'plan_element',
        'operation': 'delete',
        'entityId': elementId,
        'baseRevision': alt.revision,
        'payload': const <String, dynamic>{},
      });
    }

    if (operationen.isEmpty) {
      return PlanSpeichernErgebnis(elemente: aktuell, original: original);
    }

    final antwort = await _api.postJson('/api/sync/push', {
      'deviceId': 'flutter-plan-editor',
      'operationen': operationen,
    });

    final rohErgebnisse = antwort['ergebnisse'];
    final ergebnisse = rohErgebnisse is List ? rohErgebnisse : const [];

    final serverElemente = <String, PlanElement>{};
    final entfernt = <String>{};
    final neueOriginal = <String, PlanElement>{
      for (final element in original) element.lokalId: element,
    };
    final konflikte = <String>[];

    for (final roh in ergebnisse) {
      if (roh is! Map) continue;

      final opId = roh['clientOpId'];
      if (opId is! String) continue;

      final operation = zuordnung[opId];
      if (operation == null) continue;

      final status = roh['status'];
      final label = _label(
        operation.lokalId,
        originalProLokalId,
        aktuellProLokalId,
      );

      if (status == 'applied') {
        if (operation.art == 'delete') {
          entfernt.add(operation.lokalId);
          neueOriginal.remove(operation.lokalId);
          continue;
        }

        final payload = roh['serverPayload'];

        if (payload is Map) {
          final serverElement = planElementAusApi(
            Map<String, dynamic>.from(payload),
          ).copyWith(lokalId: operation.lokalId);

          serverElemente[operation.lokalId] = serverElement;
          neueOriginal[operation.lokalId] = serverElement;
        }
      } else if (status == 'conflict') {
        konflikte.add(
          'Konflikt bei $label: Der Serverstand wurde zwischenzeitlich '
          'geändert.',
        );
      } else {
        final fehler = roh['error'];
        konflikte.add(
          'Element $label konnte nicht gespeichert werden: '
          '${fehler is String ? fehler : 'Unbekannter Fehler'}',
        );
      }
    }

    final neueElemente = [
      for (final element in aktuell)
        if (!entfernt.contains(element.lokalId))
          serverElemente[element.lokalId] ?? element,
    ];

    final originalListe = <PlanElement>[];

    for (final element in original) {
      final ersetzt = neueOriginal[element.lokalId];
      if (ersetzt != null) originalListe.add(ersetzt);
    }

    for (final element in aktuell) {
      if (element.id == null && neueOriginal.containsKey(element.lokalId)) {
        originalListe.add(neueOriginal[element.lokalId]!);
      }
    }

    return PlanSpeichernErgebnis(
      elemente: neueElemente,
      original: originalListe,
      konflikte: konflikte,
    );
  }

  bool _geaendert(PlanElement a, PlanElement b) {
    return a.anlagenId != b.anlagenId ||
        a.symbolId != b.symbolId ||
        a.komponentenId != b.komponentenId ||
        a.x != b.x ||
        a.y != b.y ||
        a.breite != b.breite ||
        a.hoehe != b.hoehe ||
        a.rotation != b.rotation ||
        a.zIndex != b.zIndex ||
        a.bezeichnung != b.bezeichnung ||
        !_jsonGleich(a.geometrie, b.geometrie) ||
        !_jsonGleich(a.eigenschaften, b.eigenschaften);
  }

  bool _jsonGleich(Map<String, dynamic> a, Map<String, dynamic> b) {
    return jsonEncode(a) == jsonEncode(b);
  }

  String _label(
    String lokalId,
    Map<String, PlanElement> original,
    Map<String, PlanElement> aktuell,
  ) {
    final element = aktuell[lokalId] ?? original[lokalId];

    if (element == null) return lokalId;
    if (element.bezeichnung.isNotEmpty) return element.bezeichnung;

    return 'Entwurf';
  }
}

class _Operation {
  const _Operation({required this.lokalId, required this.art});

  final String lokalId;
  final String art;
}
