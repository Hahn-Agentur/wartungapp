import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/database_provider.dart';

const _qrBasisUrlKey = 'qr_basis_url';

/// Standard-Basis-URL für QR-Links, falls noch keine gepflegt wurde.
const String qrBasisUrlStandard = 'https://wartung.example.com';

/// Lokal gepflegte Basis-URL für Anlagen-QR-Links (pro Gerät).
final qrBasisUrlProvider = AsyncNotifierProvider<QrBasisUrlNotifier, String>(
  QrBasisUrlNotifier.new,
);

class QrBasisUrlNotifier extends AsyncNotifier<String> {
  @override
  Future<String> build() async {
    final gespeichert = await ref
        .read(appDatabaseProvider)
        .metaLesen(_qrBasisUrlKey);

    if (gespeichert == null || gespeichert.trim().isEmpty) {
      return qrBasisUrlStandard;
    }

    return gespeichert.trim();
  }

  /// Speichert die Basis-URL. Leere Eingabe setzt den Standard zurück.
  Future<Object?> speichern(String eingabe) async {
    final vorher = state;
    final wert = eingabe.trim().isEmpty ? qrBasisUrlStandard : eingabe.trim();

    try {
      await ref.read(appDatabaseProvider).metaSchreiben(_qrBasisUrlKey, wert);
      state = AsyncData(wert);
      return null;
    } catch (fehler) {
      state = vorher;
      return fehler;
    }
  }
}
