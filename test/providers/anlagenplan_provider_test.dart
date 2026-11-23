import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/providers/anlagenplan_provider.dart';
import 'package:wartungs_app/providers/auth_provider.dart';

import '../helpers/fake_api_client.dart';

class _PlanErstellenderApiClient extends FakeApiClient {
  final List<Map<String, dynamic>> plaene = [];

  @override
  Future<List<Map<String, dynamic>>> getJsonListe(String pfad) async {
    final uri = Uri.parse('http://fake.local$pfad');

    if (uri.path == '/api/anlagenplaene') {
      final bereichId = uri.queryParameters['bereichId'];
      return [
        for (final plan in plaene)
          if (plan['bereichId'] == bereichId) plan,
      ];
    }

    if (uri.path == '/api/plan-elemente') return const [];

    return const [];
  }

  @override
  Future<Map<String, dynamic>> postJson(
    String pfad,
    Map<String, dynamic> koerper,
  ) async {
    if (pfad == '/api/anlagenplaene') {
      final plan = {'id': 'plan-neu', 'revision': 1, ...koerper};
      plaene.add(plan);
      return plan;
    }

    return super.postJson(pfad, koerper);
  }
}

void main() {
  ProviderContainer testContainer() {
    return ProviderContainer.test(
      overrides: [
        apiClientProvider.overrideWithValue(FakeApiClient()),
        aktuellerBenutzerProvider.overrideWithValue(testBenutzer),
      ],
    );
  }

  test('lädt Plan und Elemente für einen Bereich', () async {
    final container = testContainer();

    final daten = await container.read(anlagenplanProvider('bereich-1').future);

    expect(daten, isNotNull);
    expect(daten!.plan.name, contains('Anlagenplan'));
    expect(daten.elemente, hasLength(1));
    expect(daten.elemente.single.anlagenId, 'anlage-1');
  });

  test('liefert null für einen Bereich ohne Plan', () async {
    final container = testContainer();

    final daten = await container.read(anlagenplanProvider('bereich-2').future);

    expect(daten, isNull);
  });

  test('legt einen Plan für einen Bereich ohne Plan an', () async {
    final client = _PlanErstellenderApiClient();
    final container = ProviderContainer.test(
      overrides: [
        apiClientProvider.overrideWithValue(client),
        aktuellerBenutzerProvider.overrideWithValue(testBenutzer),
      ],
    );

    expect(
      await container.read(anlagenplanProvider('bereich-2').future),
      isNull,
    );

    final fehler = await container
        .read(anlagenplanProvider('bereich-2').notifier)
        .anlegen('Halle 2');

    expect(fehler, isNull);

    final daten = container.read(anlagenplanProvider('bereich-2')).value;
    expect(daten, isNotNull);
    expect(daten!.plan.name, 'Halle 2');
    expect(daten.plan.bereichId, 'bereich-2');
  });
}
