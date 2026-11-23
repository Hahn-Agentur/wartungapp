import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/benutzer.dart';
import '../services/api_client.dart';
import 'server_provider.dart';

final tokenStoreProvider = Provider<TokenStore>(
  (ref) => const SecureTokenStore(),
);

final apiClientProvider = Provider<ApiClient>((ref) {
  final basisUrl = ref.watch(serverUrlProvider).value ?? apiBasisUrl;

  final client = ApiClient(
    baseUrl: basisUrl,
    tokenStore: ref.watch(tokenStoreProvider),
  );
  ref.onDispose(client.close);
  return client;
});

final authProvider = AsyncNotifierProvider<AuthNotifier, Benutzer?>(
  AuthNotifier.new,
);

/// Aktuell angemeldeter Benutzer, praktisch für Provider ohne eigenen
/// Ladezustand.
final aktuellerBenutzerProvider = Provider<Benutzer?>(
  (ref) => ref.watch(authProvider).value,
);

class AuthNotifier extends AsyncNotifier<Benutzer?> {
  ApiClient get _api => ref.read(apiClientProvider);

  @override
  Future<Benutzer?> build() async {
    // Erst wenn die Server-URL feststeht, ist der ApiClient gültig.
    await ref.watch(serverUrlProvider.future);

    final token = await _api.tokenStore.leseAccessToken();

    if (token == null) return null;

    try {
      return await _api.aktuellerBenutzer();
    } on ApiException catch (fehler) {
      if (fehler.istUnautorisiert) {
        await _api.tokensLoeschen();
        return null;
      }
      rethrow;
    } on FormatException {
      await _api.tokensLoeschen();
      return null;
    }
  }

  Future<void> anmelden(String email, String passwort) async {
    // Bewusst kein AsyncLoading: Der Login-Screen bleibt sichtbar und zeigt
    // seinen eigenen Spinner, bis die Anmeldung abgeschlossen ist.
    try {
      final ergebnis = await _api.anmelden(email, passwort);
      state = AsyncData(ergebnis.benutzer);
    } catch (_) {
      state = const AsyncData(null);
      rethrow;
    }
  }

  Future<void> abmelden() async {
    await _api.abmelden();
    state = const AsyncData(null);
  }

  Future<void> erneutVersuchen() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(build);
  }
}
