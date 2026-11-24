import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/benutzer.dart';
import '../services/api_client.dart';
import 'auth_provider.dart';

/// Benutzerverwaltung (nur für Administratoren).
final benutzerVerwaltungProvider =
    AsyncNotifierProvider<BenutzerVerwaltungNotifier, List<Benutzer>>(
      BenutzerVerwaltungNotifier.new,
    );

class BenutzerVerwaltungNotifier extends AsyncNotifier<List<Benutzer>> {
  ApiClient get _api => ref.read(apiClientProvider);

  @override
  Future<List<Benutzer>> build() async {
    final benutzer = ref.watch(aktuellerBenutzerProvider);

    if (benutzer == null || !benutzer.istAdmin) return const [];

    final json = await _api.getJsonListe('/api/benutzer');

    return json.map(Benutzer.ausApi).toList();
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

  Future<Object?> anlegen({
    required String name,
    required String email,
    required String passwort,
    required BenutzerRolle rolle,
  }) async {
    final vorher = state;

    try {
      await _api.postJson('/api/benutzer', {
        'name': name,
        'email': email,
        'passwort': passwort,
        'rolle': rolle.name,
      });
      state = AsyncData(await build());
      return null;
    } catch (fehler) {
      state = vorher;
      return fehler;
    }
  }

  Future<Object?> aendern(
    String id, {
    String? name,
    String? passwort,
    BenutzerRolle? rolle,
    bool? aktiv,
  }) async {
    final vorher = state;
    final koerper = <String, dynamic>{
      'name': ?name,
      'rolle': ?rolle?.name,
      'passwort': ?passwort,
      'aktiv': ?aktiv,
    };

    try {
      await _api.patchJson('/api/benutzer/$id', koerper);
      state = AsyncData(await build());
      return null;
    } catch (fehler) {
      state = vorher;
      return fehler;
    }
  }
}
