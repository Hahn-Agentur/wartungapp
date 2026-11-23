import 'package:uuid/uuid.dart';

import '../models/anlagenplan.dart';
import '../models/plan_element.dart';
import '../models/plan_symbol.dart';

Anlagenplan anlagenplanAusApi(Map<String, dynamic> json) {
  return Anlagenplan(
    id: _text(json['id']),
    bereichId: _text(json['bereichId']),
    name: _pflichtText(json['name'], 'name'),
    breite: _double(json['breite'], 420),
    hoehe: _double(json['hoehe'], 297),
    raster: _double(json['raster'], 10),
    revision: _int(json['revision'], 1),
  );
}

PlanElement planElementAusApi(Map<String, dynamic> json) {
  return PlanElement(
    lokalId: _text(json['id']) ?? const Uuid().v4(),
    id: _text(json['id']),
    planId: _text(json['planId']),
    anlagenId: _text(json['anlagenId']),
    symbolId: _text(json['symbolId']),
    komponentenId: _text(json['komponentenId']),
    geometrie: _map(json['geometrie']),
    x: _double(json['x'], 0),
    y: _double(json['y'], 0),
    breite: _double(json['breite'], 100),
    hoehe: _double(json['hoehe'], 100),
    rotation: _double(json['rotation'], 0),
    zIndex: _int(json['zIndex'], 0),
    bezeichnung: _textOder(json['bezeichnung'], ''),
    eigenschaften: _map(json['eigenschaften']),
    revision: _int(json['revision'], 1),
  );
}

PlanSymbol planSymbolAusApi(Map<String, dynamic> json) {
  return PlanSymbol(
    id: _text(json['id']),
    schluessel: _text(json['schluessel']),
    name: _pflichtText(json['name'], 'name'),
    kategorie: _textOder(json['kategorie'], 'allgemein'),
    geometrie: _map(json['geometrie']),
    standardBreite: _double(json['standardBreite'], 100),
    standardHoehe: _double(json['standardHoehe'], 100),
    empfohlenerAnlagentyp: _text(json['empfohlenerAnlagentyp']),
    version: _int(json['version'], 1),
    revision: _int(json['revision'], 1),
  );
}

Map<String, dynamic> planSymbolZuApi(
  PlanSymbol symbol, {
  bool mitRevision = false,
}) {
  return {
    'name': symbol.name,
    'kategorie': symbol.kategorie,
    'geometrie': symbol.geometrie,
    'standardBreite': symbol.standardBreite,
    'standardHoehe': symbol.standardHoehe,
    'version': symbol.version,
    if (symbol.schluessel != null && symbol.schluessel!.isNotEmpty)
      'schluessel': symbol.schluessel,
    if (symbol.empfohlenerAnlagentyp != null &&
        symbol.empfohlenerAnlagentyp!.isNotEmpty)
      'empfohlenerAnlagentyp': symbol.empfohlenerAnlagentyp,
    if (mitRevision) 'baseRevision': symbol.revision,
  };
}

String erzeugePlanSymbolSchluessel(String name) {
  var text = name.toLowerCase();

  const ersetzungen = {'ä': 'ae', 'ö': 'oe', 'ü': 'ue', 'ß': 'ss'};

  for (final eintrag in ersetzungen.entries) {
    text = text.replaceAll(eintrag.key, eintrag.value);
  }

  text = text.replaceAll(RegExp(r'[^a-z0-9]+'), '-');
  text = text.replaceAll(RegExp(r'^-+|-+$'), '');

  if (text.isEmpty) text = 'vorlage';

  return '$text-${const Uuid().v4().substring(0, 8)}';
}

Map<String, dynamic> anlagenplanZuApi(String bereichId, Anlagenplan plan) {
  return {
    'bereichId': bereichId,
    'name': plan.name,
    'breite': plan.breite,
    'hoehe': plan.hoehe,
    'raster': plan.raster,
  };
}

Map<String, dynamic> planElementZuApi(PlanElement element) {
  return {
    'planId': element.planId,
    'anlagenId': element.anlagenId,
    'symbolId': element.symbolId,
    'komponentenId': element.komponentenId,
    'geometrie': element.geometrie,
    'x': element.x,
    'y': element.y,
    'breite': element.breite,
    'hoehe': element.hoehe,
    'rotation': element.rotation,
    'zIndex': element.zIndex,
    'bezeichnung': element.bezeichnung,
    'eigenschaften': element.eigenschaften,
    'baseRevision': element.revision,
  };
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

double _double(Object? wert, double fallback) {
  if (wert is num) return wert.toDouble();
  return fallback;
}

int _int(Object? wert, int fallback) {
  if (wert is int) return wert;
  if (wert is num) return wert.toInt();
  return fallback;
}

Map<String, dynamic> _map(Object? wert) {
  return wert is Map<String, dynamic> ? wert : const {};
}
