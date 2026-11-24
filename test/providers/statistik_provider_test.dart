import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/providers/auth_provider.dart';
import 'package:wartungs_app/providers/statistik_provider.dart';

import '../helpers/fake_api_client.dart';

void main() {
  test('lädt die Unternehmens-Kennzahlen', () async {
    final container = ProviderContainer.test(
      overrides: [
        apiClientProvider.overrideWithValue(FakeApiClient()),
        aktuellerBenutzerProvider.overrideWithValue(testBenutzer),
      ],
    );

    final statistik = await container.read(statistikProvider.future);

    expect(statistik.kundenGesamt, 2);
    expect(statistik.anlagenGesamt, 2);
    expect(statistik.anlagenMitStoerungen, 1);
    expect(statistik.technikerGesamt, 1);
    expect(statistik.komponentenGesamt, 2);
  });
}
