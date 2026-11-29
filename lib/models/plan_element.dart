class PlanElement {
  const PlanElement({
    required this.lokalId,
    this.id,
    this.planId,
    this.anlagenId,
    this.symbolId,
    this.komponentenId,
    this.geometrie = const {},
    this.x = 0,
    this.y = 0,
    this.breite = 100,
    this.hoehe = 100,
    this.rotation = 0,
    this.zIndex = 0,
    this.bezeichnung = '',
    this.eigenschaften = const {},
    this.revision = 1,
  });

  /// Stabile ID für Auswahl und Undo/Redo, auch bevor das Element auf dem
  /// Server angelegt wurde.
  final String lokalId;
  final String? id;
  final String? planId;
  final String? anlagenId;
  final String? symbolId;
  final String? komponentenId;

  /// Kopie der Skizzen-Geometrie zum Zeitpunkt des Platzierens.
  final Map<String, dynamic> geometrie;

  final double x;
  final double y;
  final double breite;
  final double hoehe;
  final double rotation;
  final int zIndex;
  final String bezeichnung;
  final Map<String, dynamic> eigenschaften;
  final int revision;

  bool get istEntwurf => anlagenId == null;

  /// Eingebautes Pfeil-Werkzeug (mit Beschriftung), keine Anlagenverknüpfung.
  bool get istPfeil => eigenschaften['art'] == 'pfeil';

  /// Pfeil zeigt nach links statt nach rechts (Text bleibt aufrecht).
  bool get istUmgekehrt => eigenschaften['umgekehrt'] == true;

  PlanElement copyWith({
    String? lokalId,
    String? id,
    String? planId,
    String? anlagenId,
    String? symbolId,
    String? komponentenId,
    Map<String, dynamic>? geometrie,
    double? x,
    double? y,
    double? breite,
    double? hoehe,
    double? rotation,
    int? zIndex,
    String? bezeichnung,
    Map<String, dynamic>? eigenschaften,
    int? revision,
  }) {
    return PlanElement(
      lokalId: lokalId ?? this.lokalId,
      id: id ?? this.id,
      planId: planId ?? this.planId,
      anlagenId: anlagenId ?? this.anlagenId,
      symbolId: symbolId ?? this.symbolId,
      komponentenId: komponentenId ?? this.komponentenId,
      geometrie: geometrie ?? this.geometrie,
      x: x ?? this.x,
      y: y ?? this.y,
      breite: breite ?? this.breite,
      hoehe: hoehe ?? this.hoehe,
      rotation: rotation ?? this.rotation,
      zIndex: zIndex ?? this.zIndex,
      bezeichnung: bezeichnung ?? this.bezeichnung,
      eigenschaften: eigenschaften ?? this.eigenschaften,
      revision: revision ?? this.revision,
    );
  }

  /// Setzt oder entfernt die Verknüpfung zur Anlage.
  PlanElement mitAnlagenId(String? anlagenId) {
    return PlanElement(
      lokalId: lokalId,
      id: id,
      planId: planId,
      anlagenId: anlagenId,
      symbolId: symbolId,
      komponentenId: komponentenId,
      geometrie: geometrie,
      x: x,
      y: y,
      breite: breite,
      hoehe: hoehe,
      rotation: rotation,
      zIndex: zIndex,
      bezeichnung: bezeichnung,
      eigenschaften: eigenschaften,
      revision: revision,
    );
  }
}
