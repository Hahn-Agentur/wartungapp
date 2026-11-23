import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/wartungs_historie_eintrag.dart';
import '../services/api_client.dart';
import '../services/historie_mapper.dart';
import 'auth_provider.dart';

final wartungshistorieProvider =
    AsyncNotifierProvider.family<
      WartungshistorieNotifier,
      List<WartungsHistorieEintrag>,
      String
    >(WartungshistorieNotifier.new);

class WartungshistorieNotifier
    extends AsyncNotifier<List<WartungsHistorieEintrag>> {
  WartungshistorieNotifier(this.anlagenId);

  final String anlagenId;

  ApiClient get _api => ref.read(apiClientProvider);

  @override
  Future<List<WartungsHistorieEintrag>> build() async {
    final benutzer = ref.watch(aktuellerBenutzerProvider);

    if (benutzer == null) return const [];

    final json = await _api.getJsonListe(
      '/api/wartungshistorie'
      '?anlageId=${Uri.encodeQueryComponent(anlagenId)}&limit=500',
    );

    return json.map(historieAusApi).toList();
  }

  Future<Object?> aktualisieren() async {
    final vorher = state;

    try {
      state = AsyncData(await build());
      return null;
    } catch (fehler) {
      state = vorher;
      return fehler;
    }
  }
}
