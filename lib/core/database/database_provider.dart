import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final datenbank = AppDatabase();
  ref.onDispose(datenbank.close);
  return datenbank;
});
