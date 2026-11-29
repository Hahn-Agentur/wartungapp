// Baut und liest QR-Links für Anlagen.
//
// Format: <basisUrl>/anlage/<anlagenId>

/// Baut den QR-Link einer Anlage aus Basis-URL und Anlagen-ID.
/// Doppelte/trailing Schrägstriche in der Basis werden normalisiert.
String anlagenQrLink({required String basisUrl, required String anlagenId}) {
  final basis = basisUrl.trim().replaceAll(RegExp(r'/+$'), '');
  final id = anlagenId.trim();
  return '$basis/anlage/$id';
}

/// Liest die Anlagen-ID aus einem QR-Inhalt. Unterstützt:
/// - `<...>/anlage/<id>`
/// - `<...>?id=<id>` (bzw. `#...id=<id>`)
/// - reine UUID
///
/// Gibt `null` zurück, wenn kein gültiger Anlagen-Bezug erkannt wird.
String? anlagenIdAusQr(String payload) {
  final text = payload.trim();
  if (text.isEmpty) return null;

  final uri = Uri.tryParse(text);

  if (uri != null && uri.hasScheme) {
    final ausQuery = uri.queryParameters['id'];
    if (ausQuery != null && ausQuery.trim().isNotEmpty) {
      return ausQuery.trim();
    }

    final segmente = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    if (segmente.length >= 2 && segmente[segmente.length - 2] == 'anlage') {
      return segmente.last;
    }
    if (segmente.isNotEmpty && _istUuid(segmente.last)) {
      return segmente.last;
    }
    return null;
  }

  final teile = text.split('/').where((s) => s.isNotEmpty).toList();
  if (teile.length >= 2 && teile[teile.length - 2] == 'anlage') {
    return teile.last;
  }
  if (_istUuid(text)) return text;

  return null;
}

bool _istUuid(String wert) => RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
).hasMatch(wert);
