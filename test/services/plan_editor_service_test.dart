import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/models/plan_element.dart';
import 'package:wartungs_app/services/plan_editor_service.dart';

import '../helpers/fake_api_client.dart';

class _AufzeichnenderApiClient extends FakeApiClient {
  Map<String, dynamic>? letzteAnfrage;

  @override
  Future<Map<String, dynamic>> postJson(
    String pfad,
    Map<String, dynamic> koerper,
  ) async {
    letzteAnfrage = koerper;
    return super.postJson(pfad, koerper);
  }
}

class _KonfliktApiClient extends FakeApiClient {
  @override
  Future<Map<String, dynamic>> postJson(
    String pfad,
    Map<String, dynamic> koerper,
  ) async {
    if (pfad == '/api/sync/push') {
      final operationen = koerper['operationen'];
      final liste = operationen is List ? operationen : const [];

      return {
        'ergebnisse': [
          for (final operation in liste)
            if (operation is Map)
              {
                'clientOpId': operation['clientOpId'],
                'status': 'conflict',
                'serverRevision': 2,
                'serverPayload': const {},
              },
        ],
      };
    }

    return super.postJson(pfad, koerper);
  }
}

PlanElement element({
  required String lokalId,
  String? id,
  String? anlagenId,
  double x = 10,
  double y = 10,
}) {
  return PlanElement(
    lokalId: lokalId,
    id: id,
    planId: 'plan-1',
    anlagenId: anlagenId,
    x: x,
    y: y,
    breite: 80,
    hoehe: 50,
    geometrie: const {
      'primitive': [
        {'typ': 'rechteck', 'x': 0, 'y': 0, 'breite': 1, 'hoehe': 1},
      ],
    },
  );
}

void main() {
  test('erzeugt Create-, Update- und Delete-Operationen', () async {
    final client = _AufzeichnenderApiClient();
    final service = PlanEditorService(client);

    final vorhanden = element(
      lokalId: 'vorhanden',
      id: 'element-1',
      anlagenId: 'anlage-1',
    );
    final geloescht = element(
      lokalId: 'geloescht',
      id: 'element-2',
      anlagenId: 'anlage-2',
    );
    final geaendert = vorhanden.copyWith(x: 40);
    final neu = element(lokalId: 'neu', x: 100, y: 100);

    final ergebnis = await service.speichern(
      planId: 'plan-1',
      original: [vorhanden, geloescht],
      aktuell: [geaendert, neu],
    );

    expect(ergebnis.konflikte, isEmpty);
    expect(ergebnis.elemente, hasLength(2));
    expect(ergebnis.original, hasLength(2));

    final operationen = (client.letzteAnfrage!['operationen'] as List)
        .cast<Map>();

    expect(operationen, hasLength(3));

    final create = operationen.firstWhere(
      (operation) => operation['operation'] == 'create',
    );
    expect(create['clientOpId'], 'create-neu');
    expect((create['payload'] as Map)['planId'], 'plan-1');

    final update = operationen.firstWhere(
      (operation) => operation['operation'] == 'update',
    );
    expect(update['entityId'], 'element-1');
    expect(update['baseRevision'], 1);

    final delete = operationen.firstWhere(
      (operation) => operation['operation'] == 'delete',
    );
    expect(delete['entityId'], 'element-2');
    expect(delete['baseRevision'], 1);

    final neuesGespeichert = ergebnis.elemente.firstWhere(
      (eintrag) => eintrag.lokalId == 'neu',
    );
    expect(neuesGespeichert.id, isNotNull);
    expect(neuesGespeichert.id, startsWith('server-'));
  });

  test('behält lokale Änderungen bei Konflikten', () async {
    final client = _KonfliktApiClient();
    final service = PlanEditorService(client);

    final vorhanden = element(
      lokalId: 'vorhanden',
      id: 'element-1',
      anlagenId: 'anlage-1',
    );
    final geaendert = vorhanden.copyWith(x: 40);

    final ergebnis = await service.speichern(
      planId: 'plan-1',
      original: [vorhanden],
      aktuell: [geaendert],
    );

    expect(ergebnis.konflikte, isNotEmpty);
    expect(ergebnis.elemente.single.x, 40);
    expect(ergebnis.original.single.x, 10);
  });
}
