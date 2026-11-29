import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/komponenten_vorlage.dart';
import '../services/api_client.dart';
import '../services/komponenten_vorlage_mapper.dart';
import 'auth_provider.dart';

final komponentenvorlagenProvider =
    AsyncNotifierProvider<
      KomponentenvorlagenNotifier,
      List<KomponentenVorlage>
    >(KomponentenvorlagenNotifier.new);

class KomponentenvorlagenNotifier
    extends AsyncNotifier<List<KomponentenVorlage>> {
  ApiClient get _api => ref.read(apiClientProvider);

  @override
  Future<List<KomponentenVorlage>> build() async {
    final benutzer = ref.watch(aktuellerBenutzerProvider);

    if (benutzer == null) return const [];

    final json = await _api.getJsonListe('/api/komponentenvorlagen');

    return json.map(komponentenVorlageAusApi).toList();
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

  Future<Object?> speichern(KomponentenVorlage vorlage) async {
    final vorher = state;

    try {
      final daten = komponentenVorlageZuApi(vorlage);

      if (vorlage.id == null) {
        await _api.postJson('/api/komponentenvorlagen', daten);
      } else {
        await _api.patchJson('/api/komponentenvorlagen/${vorlage.id}', daten);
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
      await _api.delete('/api/komponentenvorlagen/$id');
      state = AsyncData(await build());
      return null;
    } catch (fehler) {
      state = vorher;
      return fehler;
    }
  }
}
