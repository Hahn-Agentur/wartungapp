import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/core/database/app_database.dart';
import 'package:wartungs_app/core/database/database_provider.dart';
import 'package:wartungs_app/providers/theme_provider.dart';

void main() {
  test('speichert und lädt den Theme-Modus', () async {
    final datenbank = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(datenbank.close);

    final container = ProviderContainer.test(
      overrides: [appDatabaseProvider.overrideWithValue(datenbank)],
    );

    expect(await container.read(themeModeProvider.future), ThemeMode.system);

    await container.read(themeModeProvider.notifier).setze(ThemeMode.dark);
    expect(container.read(themeModeProvider).value, ThemeMode.dark);

    // Ein neuer Container liest den gespeicherten Wert.
    final zweiter = ProviderContainer.test(
      overrides: [appDatabaseProvider.overrideWithValue(datenbank)],
    );

    expect(await zweiter.read(themeModeProvider.future), ThemeMode.dark);
  });
}
