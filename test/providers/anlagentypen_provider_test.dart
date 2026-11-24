import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/models/anlagentyp.dart';
import 'package:wartungs_app/providers/anlagentypen_provider.dart';
import 'package:wartungs_app/providers/auth_provider.dart';

import '../helpers/fake_api_client.dart';

void main() {
  ProviderContainer erstelleContainer() {
    return ProviderContainer.test(
      overrides: [
        apiClientProvider.overrideWithValue(FakeApiClient()),
        aktuellerBenutzerProvider.overrideWithValue(testBenutzer),
      ],
    );
  }

  test('lädt Anlagentypen mit Standardkomponenten', () async {
    final container = erstelleContainer();

    final typen = await container.read(anlagentypenProvider.future);

    expect(typen, hasLength(1));
    expect(typen.single.name, 'Rollenbahn');
    expect(typen.single.komponenten, hasLength(3));
    expect(typen.single.komponenten.first.name, 'Motor');
    expect(typen.single.komponenten.first.nummer, '');
  });

  test('legt einen Anlagentyp an und löscht ihn', () async {
    final container = erstelleContainer();
    final notifier = container.read(anlagentypenProvider.notifier);

    await container.read(anlagentypenProvider.future);

    final fehler = await notifier.speichern(
      const Anlagentyp(
        name: 'Presse',
        komponenten: [AnlagentypKomponente(name: 'Motor', stueckzahl: 2)],
      ),
    );
    expect(fehler, isNull);

    var typen = await container.read(anlagentypenProvider.future);
    expect(typen, hasLength(2));

    final neueId = typen.firstWhere((typ) => typ.name == 'Presse').id!;

    final loeschFehler = await notifier.loeschen(neueId);
    expect(loeschFehler, isNull);

    typen = await container.read(anlagentypenProvider.future);
    expect(typen, hasLength(1));
  });
}
