import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/api_client.dart';

final serverUrlStoreProvider = Provider<ServerUrlStore>(
  (ref) => const SecureServerUrlStore(),
);

/// Aktive API-Basis-URL. Startwert ist die gespeicherte Adresse, sonst
/// `apiBasisUrl` aus `--dart-define`.
final serverUrlProvider = AsyncNotifierProvider<ServerUrlNotifier, String>(
  ServerUrlNotifier.new,
);

class ServerUrlNotifier extends AsyncNotifier<String> {
  @override
  Future<String> build() async {
    final gespeichert = await ref.read(serverUrlStoreProvider).lese();
    return normalisiereBasisUrl(gespeichert) ?? apiBasisUrl;
  }

  /// Speichert die eingegebene Adresse. Wirft eine [FormatException], wenn
  /// die Eingabe keine gültige HTTP(S)-URL ist.
  Future<String> speichern(String eingabe) async {
    final url = normalisiereBasisUrl(eingabe);

    if (url == null) {
      throw const FormatException(
        'Bitte eine vollständige Adresse angeben, '
        'z. B. http://192.168.178.24:3000',
      );
    }

    await ref.read(serverUrlStoreProvider).speichere(url);
    state = AsyncData(url);
    return url;
  }
}
