import '../models/komponenten_vorlage.dart';

KomponentenVorlage komponentenVorlageAusApi(Map<String, dynamic> json) {
  return KomponentenVorlage(
    id: _text(json['id']),
    name: _textOder(json['name'], 'Komponentenvorlage'),
    beschreibung: _textOder(json['beschreibung'], ''),
    revision: _int(json['revision']),
    felder: [
      for (final eintrag in _maps(json['felder']))
        KomponentenFeld(
          id: _text(eintrag['id']),
          name: _textOder(eintrag['name'], 'Feld'),
          typ: KomponentenFeldTyp.ausSchluessel(eintrag['typ'] as String?),
          optionen: [
            for (final option in _liste(eintrag['optionen']))
              if (option is String) option,
          ],
          muster: _textOder(eintrag['muster'], ''),
        ),
    ],
  );
}

Map<String, dynamic> komponentenVorlageZuApi(KomponentenVorlage vorlage) {
  return {
    'name': vorlage.name,
    'beschreibung': vorlage.beschreibung,
    'felder': [
      for (final feld in vorlage.felder)
        {
          'name': feld.name,
          'typ': feld.typ.schluessel,
          'optionen': feld.optionen,
          'muster': feld.muster,
        },
    ],
  };
}

List<dynamic> _liste(Object? wert) => wert is List ? wert : const [];

List<Map<String, dynamic>> _maps(Object? wert) {
  if (wert is! List) return const [];
  return [
    for (final eintrag in wert)
      if (eintrag is Map<String, dynamic>) eintrag,
  ];
}

String? _text(Object? wert) {
  if (wert is String && wert.isNotEmpty) return wert;
  return null;
}

String _textOder(Object? wert, String fallback) => _text(wert) ?? fallback;

int _int(Object? wert) {
  if (wert is int) return wert;
  if (wert is num) return wert.toInt();
  return 1;
}
