class Statistik {
  const Statistik({
    required this.kundenGesamt,
    required this.anlagenGesamt,
    required this.anlagenMitStoerungen,
    required this.technikerGesamt,
    required this.komponentenGesamt,
  });

  static const leer = Statistik(
    kundenGesamt: 0,
    anlagenGesamt: 0,
    anlagenMitStoerungen: 0,
    technikerGesamt: 0,
    komponentenGesamt: 0,
  );

  final int kundenGesamt;
  final int anlagenGesamt;
  final int anlagenMitStoerungen;
  final int technikerGesamt;
  final int komponentenGesamt;

  factory Statistik.ausApi(Map<String, dynamic> json) {
    return Statistik(
      kundenGesamt: _int(json['kundenGesamt']),
      anlagenGesamt: _int(json['anlagenGesamt']),
      anlagenMitStoerungen: _int(json['anlagenMitStoerungen']),
      technikerGesamt: _int(json['technikerGesamt']),
      komponentenGesamt: _int(json['komponentenGesamt']),
    );
  }
}

int _int(Object? wert) {
  if (wert is int) return wert;
  if (wert is num) return wert.toInt();
  return 0;
}
