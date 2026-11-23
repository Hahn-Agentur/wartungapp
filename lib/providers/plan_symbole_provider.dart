import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/plan_symbol.dart';
import '../services/api_client.dart';
import '../services/plan_mapper.dart';
import 'auth_provider.dart';

final planSymboleProvider =
    AsyncNotifierProvider<PlanSymboleNotifier, List<PlanSymbol>>(
      PlanSymboleNotifier.new,
    );

class PlanSymboleNotifier extends AsyncNotifier<List<PlanSymbol>> {
  ApiClient get _api => ref.read(apiClientProvider);

  @override
  Future<List<PlanSymbol>> build() async {
    final benutzer = ref.watch(aktuellerBenutzerProvider);

    if (benutzer == null) return const [];

    final json = await _api.getJsonListe('/api/plan-symbole');

    return json.map(planSymbolAusApi).toList();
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

  Future<Object?> speichern(PlanSymbol symbol) async {
    final vorher = state;

    try {
      final mitSchluessel =
          symbol.schluessel == null || symbol.schluessel!.isEmpty
          ? symbol.copyWith(
              schluessel: erzeugePlanSymbolSchluessel(symbol.name),
            )
          : symbol;

      if (mitSchluessel.id == null) {
        await _api.postJson(
          '/api/plan-symbole',
          planSymbolZuApi(mitSchluessel),
        );
      } else {
        await _api.patchJson(
          '/api/plan-symbole/${mitSchluessel.id}',
          planSymbolZuApi(mitSchluessel, mitRevision: true),
        );
      }

      state = AsyncData(await build());
      return null;
    } catch (fehler) {
      state = vorher;
      return fehler;
    }
  }

  Future<Object?> loeschen(String id) async {
    final vorher = state;

    try {
      await _api.delete('/api/plan-symbole/$id');
      state = AsyncData(await build());
      return null;
    } catch (fehler) {
      state = vorher;
      return fehler;
    }
  }
}
