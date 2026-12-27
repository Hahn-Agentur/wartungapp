import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/api_client.dart';

final serverUrlStoreProvider = Provider<ServerUrlStore>(
  (ref) => const SecureServerUrlStore(),
);

/// Erzwingt eine verschlüsselte (`https://`) Server-Adresse.
///
/// Im Release-Build immer aktiv, damit keine Zugangsdaten im Klartext über
/// HTTP übertragen werden. In Debug-Builds und Tests per Override steuerbar.
final nurHttpsProvider = Provider<bool>((ref) => kReleaseMode);

/// Aktive API-Basis-URL. Startwert ist die gespeicherte Adresse, sonst
/// `apiBasisUrl` aus `--dart-define`.
final serverUrlProvider = AsyncNotifierProvider<ServerUrlNotifier, String>(
  ServerUrlNotifier.new,
);

class ServerUrlNotifier extends AsyncNotifier<String> {
  @override
  Future<String> build() async {
    final gespeichert = await ref.read(serverUrlStoreProvider).lese();
    return normalisiereBasisUrl(
          gespeichert,
          nurHttps: ref.read(nurHttpsProvider),
        ) ??
        apiBasisUrl;
  }

  /// Speichert die eingegebene Adresse. Wirft eine [FormatException], wenn
  /// die Eingabe keine gültige (im Release verschlüsselte) URL ist.
  Future<String> speichern(String eingabe) async {
    final nurHttps = ref.read(nurHttpsProvider);
    final url = normalisiereBasisUrl(eingabe, nurHttps: nurHttps);

    if (url == null) {
      throw FormatException(
        nurHttps
            ? 'Bitte eine vollständige, verschlüsselte Adresse mit https:// '
                  'angeben.'
            : 'Bitte eine vollständige Adresse angeben, '
                  'z. B. http://192.168.178.24:3000',
      );
    }

    await ref.read(serverUrlStoreProvider).speichere(url);
    state = AsyncData(url);
    return url;
  }
}
