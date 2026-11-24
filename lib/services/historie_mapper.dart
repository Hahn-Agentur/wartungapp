import '../models/wartungs_historie_eintrag.dart';

WartungsHistorieEintrag historieAusApi(Map<String, dynamic> json) {
  return WartungsHistorieEintrag(
    id: _textOder(json['id'], ''),
    kundenId: _textOder(json['kundenId'], ''),
    bereichId: _textOder(json['bereichId'], ''),
    anlageId: _textOder(json['anlageId'], ''),
    elementId: _text(json['elementId']),
    wartungId: _text(json['wartungId']),
    komponenteId: _text(json['komponenteId']),
    alterStatus: _textOder(json['alterStatus'], ''),
    neuerStatus: _textOder(json['neuerStatus'], ''),
    technikerId: _text(json['technikerId']),
    technikerName: _text(json['technikerName']),
    bemerkung: _textOder(json['bemerkung'], ''),
    ereignetAm: _datum(json['ereignetAm']),
    erstelltAm: _datum(json['erstelltAm']),
    clientEreignisId: _text(json['clientEreignisId']),
    kundeName: _textOder(json['kundeName'], ''),
    bereichName: _textOder(json['bereichName'], ''),
    anlageName: _textOder(json['anlageName'], ''),
    elementBezeichnung: _textOder(json['elementBezeichnung'], ''),
    komponenteName: _textOder(json['komponenteName'], ''),
    komponenteNummer: _textOder(json['komponenteNummer'], ''),
  );
}

String? _text(Object? wert) {
  if (wert is String && wert.isNotEmpty) return wert;
  return null;
}

String _textOder(Object? wert, String fallback) => _text(wert) ?? fallback;

DateTime? _datum(Object? wert) {
  if (wert is String) return DateTime.tryParse(wert);
  return null;
}
