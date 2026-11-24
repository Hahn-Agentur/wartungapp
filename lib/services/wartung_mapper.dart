import '../models/wartung.dart';

/// Formatiert ein Datum als ISO-Kalendertag (YYYY-MM-DD).
String datumZuApi(DateTime datum) {
  final jahr = datum.year.toString().padLeft(4, '0');
  final monat = datum.month.toString().padLeft(2, '0');
  final tag = datum.day.toString().padLeft(2, '0');
  return '$jahr-$monat-$tag';
}

DateTime _datumAusApi(Object? wert) {
  if (wert is String) {
    final geparst = DateTime.tryParse(wert);
    if (geparst != null) {
      return DateTime(geparst.year, geparst.month, geparst.day);
    }
  }
  return DateTime.now();
}

Wartung wartungAusApi(Map<String, dynamic> json) {
  return Wartung(
    id: _text(json['id']),
    kundenId: _pflichtText(json['kundenId'], 'kundenId'),
    bereichId: _pflichtText(json['bereichId'], 'bereichId'),
    technikerId: _pflichtText(json['technikerId'], 'technikerId'),
    titel: _textOder(json['titel'], ''),
    beschreibung: _textOder(json['beschreibung'], ''),
    startDatum: _datumAusApi(json['startDatum']),
    endDatum: _datumAusApi(json['endDatum']),
    status: WartungStatus.ausApi(_textOder(json['status'], 'geplant')),
    revision: _int(json['revision'], fallback: 1),
  );
}

Map<String, dynamic> wartungZuApi(Wartung wartung) {
  return {
    'kundenId': wartung.kundenId,
    'bereichId': wartung.bereichId,
    'technikerId': wartung.technikerId,
    'titel': wartung.titel,
    'beschreibung': wartung.beschreibung,
    'startDatum': datumZuApi(wartung.startDatum),
    'endDatum': datumZuApi(wartung.endDatum),
  };
}

Map<String, dynamic> wartungPatchZuApi(Wartung wartung) {
  return {...wartungZuApi(wartung), 'baseRevision': wartung.revision};
}

String? _text(Object? wert) {
  if (wert is String && wert.isNotEmpty) return wert;
  return null;
}

String _textOder(Object? wert, String fallback) => _text(wert) ?? fallback;

String _pflichtText(Object? wert, String feld) {
  final text = _text(wert);
  if (text == null) {
    throw FormatException('Antwort enthält kein gültiges Feld "$feld"');
  }
  return text;
}

int _int(Object? wert, {required int fallback}) {
  if (wert is int) return wert;
  if (wert is num) return wert.toInt();
  return fallback;
}
