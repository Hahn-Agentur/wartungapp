import '../models/anlagentyp.dart';

Anlagentyp anlagentypAusApi(Map<String, dynamic> json) {
  return Anlagentyp(
    id: _text(json['id']),
    name: _textOder(json['name'], 'Anlagentyp'),
    beschreibung: _textOder(json['beschreibung'], ''),
    vorlageId: _text(json['vorlageId']),
    revision: _int(json['revision'], fallback: 1),
    komponenten: [
      for (final eintrag in _maps(json['komponenten']))
        AnlagentypKomponente(
          id: _text(eintrag['id']),
          name: _textOder(eintrag['name'], 'Komponente'),
          nummer: _textOder(eintrag['nummer'], ''),
          stueckzahl: _int(eintrag['stueckzahl'], fallback: 1),
          beschreibung: _textOder(eintrag['beschreibung'], ''),
          eigenschaften: _map(eintrag['eigenschaften']),
        ),
    ],
  );
}

Map<String, dynamic> anlagentypZuApi(Anlagentyp typ) {
  return {
    'name': typ.name,
    'beschreibung': typ.beschreibung,
    'vorlageId': typ.vorlageId,
    'komponenten': [
      for (final komponente in typ.komponenten)
        {
          'name': komponente.name,
          'nummer': komponente.nummer,
          'stueckzahl': komponente.stueckzahl,
          'beschreibung': komponente.beschreibung,
          'eigenschaften': komponente.eigenschaften,
        },
    ],
  };
}

Map<String, dynamic> _map(Object? wert) {
  if (wert is Map<String, dynamic>) return wert;
  return const {};
}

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

int _int(Object? wert, {required int fallback}) {
  if (wert is int) return wert;
  if (wert is num) return wert.toInt();
  return fallback;
}
