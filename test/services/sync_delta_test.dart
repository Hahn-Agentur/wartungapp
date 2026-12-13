import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/services/sync_delta.dart';

void main() {
  Map<String, dynamic> snapshot() => {
    'cursor': 3,
    'kunden': [
      {'id': 'kunde-1', 'name': 'Alt', 'revision': 1},
    ],
    'bereiche': [
      {
        'id': 'bereich-1',
        'kundenId': 'kunde-1',
        'name': 'Halle',
        'revision': 1,
      },
    ],
    'anlagen': <Map<String, dynamic>>[],
    'komponenten': <Map<String, dynamic>>[],
    'fotos': <Map<String, dynamic>>[],
    'wartungen': <Map<String, dynamic>>[],
  };

  test('wendet Upsert an (vorhanden und neu)', () {
    final ergebnis = wendeAenderungenAn(snapshot(), [
      {
        'entity': 'kunde',
        'entityId': 'kunde-1',
        'operation': 'upsert',
        'payload': {'id': 'kunde-1', 'name': 'Neu', 'revision': 2},
      },
      {
        'entity': 'komponente',
        'entityId': 'komponente-1',
        'operation': 'upsert',
        'payload': {
          'id': 'komponente-1',
          'anlagenId': 'anlage-1',
          'name': 'Pumpe',
          'revision': 1,
        },
      },
    ]);

    final kunden = ergebnis['kunden'] as List;
    expect(kunden, hasLength(1));
    expect(kunden[0]['name'], 'Neu');

    final komponenten = ergebnis['komponenten'] as List;
    expect(komponenten, hasLength(1));
    expect(komponenten[0]['id'], 'komponente-1');
  });

  test('entfernt Einträge bei delete', () {
    final ergebnis = wendeAenderungenAn(snapshot(), [
      {
        'entity': 'bereich',
        'entityId': 'bereich-1',
        'operation': 'delete',
        'payload': {'id': 'bereich-1'},
      },
    ]);

    expect(ergebnis['bereiche'], isEmpty);
    expect(ergebnis['kunden'], hasLength(1));
  });

  test('ignoriert nicht gecachte Entitäten', () {
    final ergebnis = wendeAenderungenAn(snapshot(), [
      {
        'entity': 'anlagentyp',
        'entityId': 'at-1',
        'operation': 'upsert',
        'payload': {'id': 'at-1'},
      },
    ]);

    expect(ergebnis.containsKey('anlagentyp'), isFalse);
  });

  test('verändert den Eingabe-Snapshot nicht', () {
    final original = snapshot();

    wendeAenderungenAn(original, [
      {
        'entity': 'kunde',
        'entityId': 'kunde-1',
        'operation': 'upsert',
        'payload': {'id': 'kunde-1', 'name': 'Neu', 'revision': 2},
      },
    ]);

    expect((original['kunden'] as List)[0]['name'], 'Alt');
  });

  test('erkennt Löschungen nur für gecachte Entitäten', () {
    expect(
      enthaeltLoeschung([
        {'entity': 'anlagentyp', 'operation': 'delete'},
      ]),
      isFalse,
    );
    expect(
      enthaeltLoeschung([
        {'entity': 'kunde', 'operation': 'delete'},
      ]),
      isTrue,
    );
    expect(
      enthaeltLoeschung([
        {'entity': 'kunde', 'operation': 'upsert'},
      ]),
      isFalse,
    );
  });
}
