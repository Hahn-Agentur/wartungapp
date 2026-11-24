import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/wartungs_historie_eintrag.dart';
import '../services/historie_mapper.dart';
import 'auth_provider.dart';

/// Historie-Einträge, die einer Wartung zugeordnet sind (durchgeführte
/// Prüfungen). Grundlage für den Fortschritt "x/y geprüft".
final wartungPruefungenProvider =
    FutureProvider.family<List<WartungsHistorieEintrag>, String>((
      ref,
      wartungId,
    ) async {
      final api = ref.watch(apiClientProvider);

      final json = await api.getJsonListe(
        '/api/wartungshistorie'
        '?wartungId=${Uri.encodeQueryComponent(wartungId)}&limit=1000',
      );

      return json.map(historieAusApi).toList();
    });
