import 'firmendaten.dart';

class Bericht {
  const Bericht({
    this.id,
    this.kundeId,
    required this.kundeName,
    required this.bereichName,
    this.kundeNummer = '',
    this.zeitraumVon,
    this.zeitraumBis,
    required this.erstelltAm,
    this.firma,
    this.planBreite = 420,
    this.planHoehe = 297,
    this.planElemente = const [],
    this.anlagen = const [],
  });

  /// Server-UUID des Berichts (sobald gespeichert).
  final String? id;

  /// Server-ID des Kunden (für Suche/Filter).
  final String? kundeId;
  final String kundeName;
  final String bereichName;
  final String kundeNummer;
  final DateTime? zeitraumVon;
  final DateTime? zeitraumBis;
  final DateTime erstelltAm;

  /// Firmendaten (Snapshot beim Erstellen des Berichts).
  final Firmendaten? firma;
  final double planBreite;
  final double planHoehe;
  final List<BerichtPlanElement> planElemente;
  final List<BerichtAnlage> anlagen;

  Map<String, dynamic> toJson() {
    return {
      'kundeNummer': kundeNummer,
      'firma': firma?.toJson(),
      'planBreite': planBreite,
      'planHoehe': planHoehe,
      'planElemente': [for (final element in planElemente) element.toJson()],
      'anlagen': [for (final anlage in anlagen) anlage.toJson()],
    };
  }

  factory Bericht.ausJson({
    String? id,
    String? kundeId,
    required String kundeName,
    required String bereichName,
    DateTime? zeitraumVon,
    DateTime? zeitraumBis,
    required DateTime erstelltAm,
    required Map<String, dynamic> daten,
  }) {
    final firmaDaten = daten['firma'];
    return Bericht(
      id: id,
      kundeId: kundeId,
      kundeName: kundeName,
      bereichName: bereichName,
      kundeNummer: _text(daten['kundeNummer']),
      zeitraumVon: zeitraumVon,
      zeitraumBis: zeitraumBis,
      erstelltAm: erstelltAm,
      firma: firmaDaten is Map<String, dynamic>
          ? Firmendaten.ausJson(firmaDaten)
          : null,
      planBreite: _zahl(daten['planBreite'], 420),
      planHoehe: _zahl(daten['planHoehe'], 297),
      planElemente: [
        for (final eintrag in _liste(daten['planElemente']))
          BerichtPlanElement.ausJson(eintrag),
      ],
      anlagen: [
        for (final eintrag in _liste(daten['anlagen']))
          BerichtAnlage.ausJson(eintrag),
      ],
    );
  }
}

class BerichtAnlage {
  const BerichtAnlage({
    required this.id,
    required this.name,
    required this.nummer,
    required this.typ,
    required this.status,
    this.komponenten = const [],
  });

  final String id;
  final String name;
  final String nummer;
  final String typ;
  final String status;
  final List<BerichtKomponente> komponenten;

  int get anzahlInOrdnung => _anzahl('inOrdnung');
  int get anzahlInBeobachtung => _anzahl('inBeobachtung');
  int get anzahlNichtInOrdnung => _anzahl('nichtInOrdnung');

  int _anzahl(String status) {
    return komponenten
        .where((komponente) => komponente.status == status)
        .length;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'nummer': nummer,
      'typ': typ,
      'status': status,
      'komponenten': [for (final k in komponenten) k.toJson()],
    };
  }

  factory BerichtAnlage.ausJson(Map<String, dynamic> json) {
    return BerichtAnlage(
      id: _text(json['id']),
      name: _text(json['name']),
      nummer: _text(json['nummer']),
      typ: _text(json['typ']),
      status: _text(json['status']),
      komponenten: [
        for (final eintrag in _liste(json['komponenten']))
          BerichtKomponente.ausJson(eintrag),
      ],
    );
  }
}

class BerichtKomponente {
  const BerichtKomponente({
    required this.id,
    required this.name,
    required this.nummer,
    required this.stueckzahl,
    required this.beschreibung,
    required this.status,
    this.letzteBemerkung,
    this.letzteBemerkungAm,
    this.fotos = const [],
    this.eigenschaften = const {},
  });

  final String id;
  final String name;
  final String nummer;
  final int stueckzahl;
  final String beschreibung;
  final String status;
  final String? letzteBemerkung;
  final DateTime? letzteBemerkungAm;
  final List<BerichtFoto> fotos;

  /// Benutzerdefinierte Komponenteneigenschaften (Snapshot).
  final Map<String, dynamic> eigenschaften;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'nummer': nummer,
      'stueckzahl': stueckzahl,
      'beschreibung': beschreibung,
      'status': status,
      'letzteBemerkung': letzteBemerkung,
      'letzteBemerkungAm': letzteBemerkungAm?.toIso8601String(),
      'fotos': [for (final foto in fotos) foto.toJson()],
      'eigenschaften': eigenschaften,
    };
  }

  factory BerichtKomponente.ausJson(Map<String, dynamic> json) {
    return BerichtKomponente(
      id: _text(json['id']),
      name: _text(json['name']),
      nummer: _text(json['nummer']),
      stueckzahl: _int(json['stueckzahl'], 1),
      beschreibung: _text(json['beschreibung']),
      status: _text(json['status']),
      letzteBemerkung: _textOderNull(json['letzteBemerkung']),
      letzteBemerkungAm: _datum(json['letzteBemerkungAm']),
      fotos: [
        for (final eintrag in _liste(json['fotos']))
          BerichtFoto.ausJson(eintrag),
      ],
      eigenschaften: json['eigenschaften'] is Map<String, dynamic>
          ? json['eigenschaften'] as Map<String, dynamic>
          : const {},
    );
  }
}

class BerichtFoto {
  const BerichtFoto({
    required this.beschreibung,
    required this.pfad,
    required this.mimeTyp,
    this.serverFotoId,
    this.clientFotoId,
    this.aufgenommenAm,
  });

  final String beschreibung;

  /// Lokaler Pfad zum Zeitpunkt der Berichtserstellung (kann veralten).
  final String pfad;
  final String mimeTyp;

  /// Stabile Server-ID des Fotos (für geräteübergreifende Anzeige).
  final String? serverFotoId;

  /// Stabile Client-ID (idempotenter Upload).
  final String? clientFotoId;
  final DateTime? aufgenommenAm;

  Map<String, dynamic> toJson() {
    return {
      'beschreibung': beschreibung,
      'pfad': pfad,
      'mimeTyp': mimeTyp,
      'serverFotoId': serverFotoId,
      'clientFotoId': clientFotoId,
      'aufgenommenAm': aufgenommenAm?.toIso8601String(),
    };
  }

  factory BerichtFoto.ausJson(Map<String, dynamic> json) {
    return BerichtFoto(
      beschreibung: _text(json['beschreibung']),
      pfad: _text(json['pfad']),
      mimeTyp: _text(json['mimeTyp']),
      serverFotoId: _textOderNull(json['serverFotoId']),
      clientFotoId: _textOderNull(json['clientFotoId']),
      aufgenommenAm: _datum(json['aufgenommenAm']),
    );
  }
}

class BerichtPlanElement {
  const BerichtPlanElement({
    this.anlagenId,
    required this.anlagenNummer,
    required this.anlagenStatus,
    this.bezeichnung = '',
    this.istPfeil = false,
    this.umgekehrt = false,
    this.geometrie = const {},
    required this.x,
    required this.y,
    required this.breite,
    required this.hoehe,
    required this.rotation,
    required this.zIndex,
  });

  final String? anlagenId;
  final String anlagenNummer;
  final String anlagenStatus;

  /// Beschriftung eines Pfeil-Werkzeugs (leer bei normalen Elementen).
  final String bezeichnung;

  /// Ob das Element ein eingebautes Pfeil-Werkzeug ist.
  final bool istPfeil;

  /// Ob der Pfeil nach links zeigt.
  final bool umgekehrt;
  final Map<String, dynamic> geometrie;
  final double x;
  final double y;
  final double breite;
  final double hoehe;
  final double rotation;
  final int zIndex;

  Map<String, dynamic> toJson() {
    return {
      'anlagenId': anlagenId,
      'anlagenNummer': anlagenNummer,
      'anlagenStatus': anlagenStatus,
      'bezeichnung': bezeichnung,
      'istPfeil': istPfeil,
      'umgekehrt': umgekehrt,
      'geometrie': geometrie,
      'x': x,
      'y': y,
      'breite': breite,
      'hoehe': hoehe,
      'rotation': rotation,
      'zIndex': zIndex,
    };
  }

  factory BerichtPlanElement.ausJson(Map<String, dynamic> json) {
    return BerichtPlanElement(
      anlagenId: _textOderNull(json['anlagenId']),
      anlagenNummer: _text(json['anlagenNummer']),
      anlagenStatus: _text(json['anlagenStatus']),
      bezeichnung: _text(json['bezeichnung']),
      istPfeil: json['istPfeil'] == true,
      umgekehrt: json['umgekehrt'] == true,
      geometrie: json['geometrie'] is Map<String, dynamic>
          ? json['geometrie'] as Map<String, dynamic>
          : const {},
      x: _zahl(json['x'], 0),
      y: _zahl(json['y'], 0),
      breite: _zahl(json['breite'], 100),
      hoehe: _zahl(json['hoehe'], 100),
      rotation: _zahl(json['rotation'], 0),
      zIndex: _int(json['zIndex'], 0),
    );
  }
}

List<Map<String, dynamic>> _liste(Object? wert) {
  if (wert is! List) return const [];

  return [
    for (final eintrag in wert)
      if (eintrag is Map<String, dynamic>) eintrag,
  ];
}

String _text(Object? wert) {
  return wert is String ? wert : '';
}

String? _textOderNull(Object? wert) {
  if (wert is String && wert.isNotEmpty) return wert;
  return null;
}

int _int(Object? wert, int fallback) {
  if (wert is int) return wert;
  if (wert is num) return wert.toInt();
  return fallback;
}

double _zahl(Object? wert, double fallback) {
  if (wert is num) return wert.toDouble();
  return fallback;
}

DateTime? _datum(Object? wert) {
  if (wert is String) return DateTime.tryParse(wert);
  return null;
}
