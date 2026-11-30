import '../models/anlage.dart';
import '../models/anlagen_komponente.dart';
import '../models/bereich.dart';
import '../models/kunde.dart';
import '../models/komponenten_status.dart';

const _statusApi = {
  KomponentenStatus.inOrdnung: 'inOrdnung',
  KomponentenStatus.inBeobachtung: 'inBeobachtung',
  KomponentenStatus.nichtInOrdnung: 'nichtInOrdnung',
};

String statusZuApi(KomponentenStatus status) => _statusApi[status]!;

KomponentenStatus statusAusApi(String wert) {
  return switch (wert) {
    'inOrdnung' => KomponentenStatus.inOrdnung,
    'inBeobachtung' => KomponentenStatus.inBeobachtung,
    'nichtInOrdnung' => KomponentenStatus.nichtInOrdnung,
    _ => throw FormatException('Unbekannter Status: $wert'),
  };
}

List<Kunde> kundenAusSnapshot(Map<String, dynamic> snapshot) {
  final komponenten = _maps(snapshot['komponenten']).map(komponenteAusApi);
  final komponentenProAnlage = <String, List<AnlagenKomponente>>{};

  for (final komponente in komponenten) {
    final anlagenId = komponente.anlagenId;
    if (anlagenId == null) continue;
    komponentenProAnlage.putIfAbsent(anlagenId, () => []).add(komponente);
  }

  final anlagen = _maps(snapshot['anlagen']).map(anlageAusApi).map((anlage) {
    final id = anlage.id;
    return anlage.copyWith(
      komponenten: id == null ? const [] : komponentenProAnlage[id] ?? const [],
    );
  });
  final anlagenProBereich = <String, List<Anlage>>{};

  for (final anlage in anlagen) {
    final bereicheId = anlage.bereicheId;
    if (bereicheId == null) continue;
    anlagenProBereich.putIfAbsent(bereicheId, () => []).add(anlage);
  }

  final bereiche = _maps(snapshot['bereiche'])
      .map(bereichAusApi)
      .map((bereich) {
        final id = bereich.id;
        return bereich.copyWith(
          anlagen: id == null ? const [] : anlagenProBereich[id] ?? const [],
        );
      });
  final bereicheProKunde = <String, List<Bereich>>{};

  for (final bereich in bereiche) {
    final kundenId = bereich.kundenId;
    if (kundenId == null) continue;
    bereicheProKunde.putIfAbsent(kundenId, () => []).add(bereich);
  }

  return _maps(snapshot['kunden']).map((json) {
    final kunde = kundeAusApi(json);
    final id = kunde.id;
    return kunde.copyWith(
      bereiche: id == null ? const [] : bereicheProKunde[id] ?? const [],
    );
  }).toList();
}

Kunde kundeAusApi(Map<String, dynamic> json) {
  return Kunde(
    id: _text(json['id']),
    name: _pflichtText(json['name'], 'name'),
    nummer: _pflichtText(json['nummer'], 'nummer'),
    adresse: _textOder(json['adresse'], ''),
    ansprechpartner: _textOder(json['ansprechpartner'], ''),
    telefon: _textOder(json['telefon'], ''),
    email: _textOder(json['email'], ''),
    revision: _int(json['revision'], fallback: 1),
  );
}

Bereich bereichAusApi(Map<String, dynamic> json) {
  return Bereich(
    id: _text(json['id']),
    kundenId: _text(json['kundenId']),
    name: _pflichtText(json['name'], 'name'),
    beschreibung: _textOder(json['beschreibung'], ''),
    revision: _int(json['revision'], fallback: 1),
  );
}

Anlage anlageAusApi(Map<String, dynamic> json) {
  return Anlage(
    id: _text(json['id']),
    bereicheId: _text(json['bereicheId']),
    name: _pflichtText(json['name'], 'name'),
    nummer: _pflichtText(json['nummer'], 'nummer'),
    typ: _textOder(json['typ'], ''),
    beschreibung: _textOder(json['beschreibung'], ''),
    revision: _int(json['revision'], fallback: 1),
    serverFotoPfad: _text(json['fotoPfad']),
  );
}

AnlagenKomponente komponenteAusApi(Map<String, dynamic> json) {
  return AnlagenKomponente(
    id: _text(json['id']),
    anlagenId: _text(json['anlagenId']),
    name: _pflichtText(json['name'], 'name'),
    nummer: _textOder(json['nummer'], ''),
    stueckzahl: _int(json['stueckzahl'], fallback: 1),
    beschreibung: _textOder(json['beschreibung'], ''),
    status: statusAusApi(_textOder(json['status'], 'inOrdnung')),
    revision: _int(json['revision'], fallback: 1),
    erstelltVon: _text(json['erstelltVon']),
    eigenschaften: _map(json['eigenschaften']),
  );
}

Map<String, dynamic> kundeZuApi(Kunde kunde) {
  return {
    'name': kunde.name,
    'nummer': kunde.nummer,
    'adresse': kunde.adresse,
    'ansprechpartner': kunde.ansprechpartner,
    'telefon': kunde.telefon,
    'email': kunde.email,
  };
}

Map<String, dynamic> kundePatchZuApi(Kunde kunde) {
  return {
    'name': kunde.name,
    'nummer': kunde.nummer,
    'adresse': kunde.adresse,
    'ansprechpartner': kunde.ansprechpartner,
    'telefon': kunde.telefon,
    'email': kunde.email,
    'baseRevision': kunde.revision,
  };
}

Map<String, dynamic> bereichZuApi(String kundenId, Bereich bereich) {
  return {
    'kundenId': kundenId,
    'name': bereich.name,
    'beschreibung': bereich.beschreibung,
  };
}

Map<String, dynamic> bereichPatchZuApi(Bereich bereich) {
  return {
    'name': bereich.name,
    'beschreibung': bereich.beschreibung,
    'baseRevision': bereich.revision,
  };
}

Map<String, dynamic> anlageZuApi(String bereicheId, Anlage anlage) {
  return {
    'bereicheId': bereicheId,
    'name': anlage.name,
    'nummer': anlage.nummer,
    'typ': anlage.typ,
    'beschreibung': anlage.beschreibung,
  };
}

Map<String, dynamic> anlagePatchZuApi(Anlage anlage) {
  return {
    'name': anlage.name,
    'nummer': anlage.nummer,
    'typ': anlage.typ,
    'beschreibung': anlage.beschreibung,
    'baseRevision': anlage.revision,
  };
}

Map<String, dynamic> komponenteZuApi(
  String anlagenId,
  AnlagenKomponente komponente,
) {
  return {
    'anlagenId': anlagenId,
    'name': komponente.name,
    'nummer': komponente.nummer,
    'stueckzahl': komponente.stueckzahl,
    'beschreibung': komponente.beschreibung,
    'status': statusZuApi(komponente.status),
    'eigenschaften': komponente.eigenschaften,
  };
}

Map<String, dynamic> komponentePatchZuApi(AnlagenKomponente komponente) {
  return {
    'name': komponente.name,
    'nummer': komponente.nummer,
    'stueckzahl': komponente.stueckzahl,
    'beschreibung': komponente.beschreibung,
    'eigenschaften': komponente.eigenschaften,
    'baseRevision': komponente.revision,
  };
}

Map<String, dynamic> statusWechselZuApi(
  KomponentenStatus neuerStatus,
  String bemerkung, {
  String? wartungId,
}) {
  return {
    'neuerStatus': statusZuApi(neuerStatus),
    'bemerkung': bemerkung,
    'wartungId': ?wartungId,
  };
}

List<Map<String, dynamic>> _maps(Object? wert) {
  if (wert is! List) return const [];
  return [
    for (final eintrag in wert)
      if (eintrag is Map<String, dynamic>) eintrag,
  ];
}

String? _text(Object? wert, {String? fallback}) {
  if (wert is String && wert.isNotEmpty) return wert;
  return fallback;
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

Map<String, dynamic> _map(Object? wert) {
  if (wert is Map<String, dynamic>) return wert;
  return const {};
}
