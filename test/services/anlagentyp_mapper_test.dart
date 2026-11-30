import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/services/anlagentyp_mapper.dart';

void main() {
  test('Anlagentyp-Komponente liest und schreibt Eigenschaften', () {
    final typ = anlagentypAusApi(const {
      'id': 't-1',
      'name': 'Rollenbahn',
      'beschreibung': '',
      'revision': 1,
      'komponenten': [
        {
          'id': 'k-1',
          'name': 'Motor',
          'nummer': '',
          'stueckzahl': 1,
          'beschreibung': '',
          'eigenschaften': {'Leistung': '5 kW', 'Hersteller': 'Siemens'},
        },
      ],
    });

    expect(typ.komponenten, hasLength(1));
    expect(typ.komponenten.first.eigenschaften, {
      'Leistung': '5 kW',
      'Hersteller': 'Siemens',
    });

    final json = anlagentypZuApi(typ);
    final komponenten = json['komponenten']! as List<dynamic>;
    final erste = komponenten.first as Map<String, dynamic>;

    expect(erste['eigenschaften'], {
      'Leistung': '5 kW',
      'Hersteller': 'Siemens',
    });
  });

  test('Fehlende Eigenschaften ergeben eine leere Map', () {
    final typ = anlagentypAusApi(const {
      'name': 'Presse',
      'komponenten': [
        {'name': 'Stempel', 'stueckzahl': 1},
      ],
    });

    expect(typ.komponenten.first.eigenschaften, isEmpty);
  });
}
