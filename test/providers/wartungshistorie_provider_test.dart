import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/providers/auth_provider.dart';
import 'package:wartungs_app/providers/wartungshistorie_provider.dart';

import '../helpers/fake_api_client.dart';

void main() {
  ProviderContainer testContainer() {
    return ProviderContainer.test(
      overrides: [
        apiClientProvider.overrideWithValue(FakeApiClient()),
        aktuellerBenutzerProvider.overrideWithValue(testBenutzer),
      ],
    );
  }

  test('lädt die Historie einer Anlage', () async {
    final container = testContainer();

    final eintraege = await container.read(
      wartungshistorieProvider('anlage-1').future,
    );

    expect(eintraege, hasLength(2));
    expect(eintraege.first.neuerStatus, 'nichtInOrdnung');
    expect(eintraege.first.technikerName, 'Test Admin');
  });

  test('liefert eine leere Historie für andere Anlagen', () async {
    final container = testContainer();

    final eintraege = await container.read(
      wartungshistorieProvider('anlage-2').future,
    );

    expect(eintraege, isEmpty);
  });
}
