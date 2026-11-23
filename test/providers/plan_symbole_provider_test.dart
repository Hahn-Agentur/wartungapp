import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/models/plan_symbol.dart';
import 'package:wartungs_app/providers/auth_provider.dart';
import 'package:wartungs_app/providers/plan_symbole_provider.dart';

import '../helpers/fake_api_client.dart';

class _VorlagenApiClient extends FakeApiClient {
  _VorlagenApiClient()
    : symbole = [
        {
          'id': 'symbol-1',
          'schluessel': 'rollenbahn',
          'name': 'Rollenbahn',
          'kategorie': 'Fördertechnik',
          'geometrie': {
            'primitive': [
              {'typ': 'rechteck', 'x': 0, 'y': 0, 'breite': 1, 'hoehe': 1},
            ],
          },
          'standardBreite': 140,
          'standardHoehe': 35,
          'empfohlenerAnlagentyp': 'Rollenbahn',
          'revision': 1,
        },
      ];

  final List<Map<String, dynamic>> symbole;
  var _zaehler = 0;

  @override
  Future<List<Map<String, dynamic>>> getJsonListe(String pfad) async {
    if (pfad == '/api/plan-symbole') return List.of(symbole);

    return super.getJsonListe(pfad);
  }

  @override
  Future<Map<String, dynamic>> postJson(
    String pfad,
    Map<String, dynamic> koerper,
  ) async {
    if (pfad == '/api/plan-symbole') {
      _zaehler++;
      final neu = {'id': 'symbol-neu-$_zaehler', 'revision': 1, ...koerper};
      symbole.add(neu);
      return neu;
    }

    return super.postJson(pfad, koerper);
  }

  @override
  Future<Map<String, dynamic>> patchJson(
    String pfad,
    Map<String, dynamic> koerper,
  ) async {
    if (pfad.startsWith('/api/plan-symbole/')) {
      final id = pfad.split('/').last;
      final index = symbole.indexWhere((eintrag) => eintrag['id'] == id);

      if (index >= 0) {
        symbole[index] = {
          ...symbole[index],
          ...koerper,
          'id': id,
          'revision': 2,
        };
        return symbole[index];
      }
    }

    return super.patchJson(pfad, koerper);
  }

  @override
  Future<void> delete(String pfad, {Map<String, dynamic>? koerper}) async {
    if (pfad.startsWith('/api/plan-symbole/')) {
      final id = pfad.split('/').last;
      symbole.removeWhere((eintrag) => eintrag['id'] == id);
      return;
    }

    return super.delete(pfad, koerper: koerper);
  }
}

void main() {
  ProviderContainer testContainer(_VorlagenApiClient client) {
    return ProviderContainer.test(
      overrides: [
        apiClientProvider.overrideWithValue(client),
        aktuellerBenutzerProvider.overrideWithValue(testBenutzer),
      ],
    );
  }

  test('lädt alle Vorlagen ohne harten Schlüssel-Filter', () async {
    final client = _VorlagenApiClient();
    final container = testContainer(client);

    final symbole = await container.read(planSymboleProvider.future);

    expect(symbole, hasLength(1));
    expect(symbole.single.schluessel, 'rollenbahn');
  });

  test('legt eine Vorlage an und erzeugt einen Schlüssel', () async {
    final client = _VorlagenApiClient();
    final container = testContainer(client);

    await container.read(planSymboleProvider.future);

    final fehler = await container
        .read(planSymboleProvider.notifier)
        .speichern(
          const PlanSymbol(
            name: 'Hubtisch Spezial',
            kategorie: 'Fördertechnik',
            geometrie: {
              'primitive': [
                {'typ': 'rechteck', 'x': 0, 'y': 0, 'breite': 1, 'hoehe': 1},
              ],
            },
            standardBreite: 70,
            standardHoehe: 55,
            empfohlenerAnlagentyp: 'Hubtisch',
          ),
        );

    expect(fehler, isNull);

    final symbole = container.read(planSymboleProvider).value!;
    expect(symbole, hasLength(2));

    final neu = symbole.firstWhere(
      (symbol) => symbol.name == 'Hubtisch Spezial',
    );
    expect(neu.schluessel, isNotNull);
    expect(neu.id, isNotNull);
  });

  test('bearbeitet und löscht eine Vorlage', () async {
    final client = _VorlagenApiClient();
    final container = testContainer(client);

    await container.read(planSymboleProvider.future);

    final vorhanden = container.read(planSymboleProvider).value!.single;

    final bearbeitet = await container
        .read(planSymboleProvider.notifier)
        .speichern(vorhanden.copyWith(name: 'Rollenbahn neu'));
    expect(bearbeitet, isNull);

    expect(
      container.read(planSymboleProvider).value!.single.name,
      'Rollenbahn neu',
    );

    final geloescht = await container
        .read(planSymboleProvider.notifier)
        .loeschen(vorhanden.id!);
    expect(geloescht, isNull);
    expect(container.read(planSymboleProvider).value, isEmpty);
  });
}
