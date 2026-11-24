import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/anlagentyp.dart';
import '../services/anlagentyp_mapper.dart';
import '../services/api_client.dart';
import 'auth_provider.dart';

final anlagentypenProvider =
    AsyncNotifierProvider<AnlagentypenNotifier, List<Anlagentyp>>(
      AnlagentypenNotifier.new,
    );

class AnlagentypenNotifier extends AsyncNotifier<List<Anlagentyp>> {
  ApiClient get _api => ref.read(apiClientProvider);

  @override
  Future<List<Anlagentyp>> build() async {
    final benutzer = ref.watch(aktuellerBenutzerProvider);

    if (benutzer == null) return const [];

    final json = await _api.getJsonListe('/api/anlagentypen');

    return json.map(anlagentypAusApi).toList();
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

  Future<Object?> speichern(Anlagentyp typ) async {
    final vorher = state;

    try {
      if (typ.id == null) {
        await _api.postJson('/api/anlagentypen', anlagentypZuApi(typ));
      } else {
        await _api.patchJson(
          '/api/anlagentypen/${typ.id}',
          anlagentypZuApi(typ),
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
      await _api.delete('/api/anlagentypen/$id');
      state = AsyncData(await build());
      return null;
    } catch (fehler) {
      state = vorher;
      return fehler;
    }
  }
}
