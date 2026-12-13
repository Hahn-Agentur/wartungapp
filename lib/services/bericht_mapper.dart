import '../models/bericht.dart';

/// Wandelt einen Bericht in die Nutzlast für `POST /api/berichte`.
Map<String, dynamic> berichtZuApi(Bericht bericht) {
  return {
    'kundeId': bericht.kundeId,
    'kundeName': bericht.kundeName,
    'bereichName': bericht.bereichName,
    'kundeNummer': bericht.kundeNummer,
    'zeitraumVon': bericht.zeitraumVon?.toUtc().toIso8601String(),
    'zeitraumBis': bericht.zeitraumBis?.toUtc().toIso8601String(),
    'erstelltAm': bericht.erstelltAm.toUtc().toIso8601String(),
    'daten': bericht.toJson(),
  };
}

/// Baut einen Bericht aus der API-Antwort (`GET /api/berichte`).
Bericht berichtAusApi(Map<String, dynamic> json) {
  final daten = json['daten'];

  return Bericht.ausJson(
    id: _text(json['id']),
    kundeId: _text(json['kundeId']),
    kundeName: _textOder(json['kundeName'], ''),
    bereichName: _textOder(json['bereichName'], ''),
    zeitraumVon: _datum(json['zeitraumVon']),
    zeitraumBis: _datum(json['zeitraumBis']),
    erstelltAm: _datum(json['erstelltAm']) ?? DateTime.now(),
    daten: {
      // In der Liste (Metadaten) fehlt `daten`; die Kundennummer kommt dann
      // aus dem Top-Level-Feld.
      'kundeNummer': _textOder(json['kundeNummer'], ''),
      if (daten is Map<String, dynamic>) ...daten,
    },
  );
}

String? _text(Object? wert) {
  if (wert is String && wert.isNotEmpty) return wert;
  return null;
}

String _textOder(Object? wert, String fallback) => _text(wert) ?? fallback;

DateTime? _datum(Object? wert) {
  if (wert is String && wert.isNotEmpty) return DateTime.tryParse(wert);
  return null;
}
