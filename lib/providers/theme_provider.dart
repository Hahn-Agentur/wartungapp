import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../core/database/database_provider.dart';

const _themeModeKey = 'theme_mode';

/// Gewählter Darstellungsmodus (System/Hell/Dunkel), lokal gespeichert.
final themeModeProvider = AsyncNotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class ThemeModeNotifier extends AsyncNotifier<ThemeMode> {
  AppDatabase get _db => ref.read(appDatabaseProvider);

  @override
  Future<ThemeMode> build() async {
    final gespeichert = await _db.metaLesen(_themeModeKey);
    return _vonApi(gespeichert);
  }

  Future<void> setze(ThemeMode modus) async {
    state = AsyncData(modus);
    await _db.metaSchreiben(_themeModeKey, _zuApi(modus));
  }

  ThemeMode _vonApi(String? wert) {
    return switch (wert) {
      'hell' => ThemeMode.light,
      'dunkel' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  String _zuApi(ThemeMode modus) {
    return switch (modus) {
      ThemeMode.light => 'hell',
      ThemeMode.dark => 'dunkel',
      ThemeMode.system => 'system',
    };
  }
}
