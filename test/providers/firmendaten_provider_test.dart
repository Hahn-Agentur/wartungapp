import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/core/database/app_database.dart';
import 'package:wartungs_app/core/database/database_provider.dart';
import 'package:wartungs_app/models/firmendaten.dart';
import 'package:wartungs_app/providers/firmendaten_provider.dart';

void main() {
  test('speichert und lädt Firmendaten', () async {
    final datenbank = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(datenbank.close);

    final container = ProviderContainer.test(
      overrides: [appDatabaseProvider.overrideWithValue(datenbank)],
    );

    expect(
      await container.read(firmendatenProvider.future),
      const Firmendaten(),
    );

    final fehler = await container
        .read(firmendatenProvider.notifier)
        .speichern(
          const Firmendaten(
            name: 'Muster GmbH',
            adresse: 'Musterweg 1',
            telefon: '0721 123456',
            email: 'info@muster.de',
            webseite: 'muster.de',
          ),
        );
    expect(fehler, isNull);

    final zweiter = ProviderContainer.test(
      overrides: [appDatabaseProvider.overrideWithValue(datenbank)],
    );

    final geladen = await zweiter.read(firmendatenProvider.future);
    expect(geladen.name, 'Muster GmbH');
    expect(geladen.email, 'info@muster.de');
    expect(geladen.istLeer, isFalse);
  });
}
