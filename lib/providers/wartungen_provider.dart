import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/wartung.dart';
import '../services/api_client.dart';
import '../services/wartung_mapper.dart';
import 'auth_provider.dart';

final wartungenProvider =
    AsyncNotifierProvider<WartungenNotifier, List<Wartung>>(
      WartungenNotifier.new,
    );

class WartungenNotifier extends AsyncNotifier<List<Wartung>> {
  ApiClient get _api => ref.read(apiClientProvider);

  @override
  Future<List<Wartung>> build() async {
    final benutzer = ref.watch(aktuellerBenutzerProvider);

    if (benutzer == null) return const [];

    final json = await _api.getJsonListe('/api/wartungen');
    final alle = json.map(wartungAusApi).toList();

    if (benutzer.istAdmin) return alle;

    return [
      for (final wartung in alle)
        if (wartung.technikerId == benutzer.id) wartung,
    ];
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

  Future<Object?> anlegen(Wartung wartung) async {
    final vorher = state;

    try {
      await _api.postJson('/api/wartungen', wartungZuApi(wartung));
      state = AsyncData(await build());
      return null;
    } catch (fehler) {
      state = vorher;
      return fehler;
    }
  }

  Future<Object?> bearbeiten(String id, Wartung wartung) async {
    final vorher = state;

    try {
      await _api.patchJson('/api/wartungen/$id', wartungPatchZuApi(wartung));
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
      await _api.delete('/api/wartungen/$id');
      state = AsyncData(await build());
      return null;
    } catch (fehler) {
      state = vorher;
      return fehler;
    }
  }

  Future<Object?> statusSetzen(String id, WartungStatus status) async {
    final vorher = state;

    try {
      await _api.postJson('/api/wartungen/$id/status', {'status': status.name});
      state = AsyncData(await build());
      return null;
    } catch (fehler) {
      state = vorher;
      return fehler;
    }
  }
}
