import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/statistik.dart';
import 'auth_provider.dart';

/// Unternehmens-Kennzahlen für die Dashboard-Infotafel.
final statistikProvider = FutureProvider<Statistik>((ref) async {
  final benutzer = ref.watch(aktuellerBenutzerProvider);

  if (benutzer == null) return Statistik.leer;

  final api = ref.watch(apiClientProvider);
  final json = await api.getJson('/api/statistik');

  return Statistik.ausApi(json);
});
