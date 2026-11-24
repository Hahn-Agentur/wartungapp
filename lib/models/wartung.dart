enum WartungStatus {
  geplant('Geplant'),
  inArbeit('In Arbeit'),
  abgeschlossen('Abgeschlossen');

  const WartungStatus(this.label);

  final String label;

  static WartungStatus ausApi(String wert) {
    return switch (wert) {
      'geplant' => WartungStatus.geplant,
      'inArbeit' => WartungStatus.inArbeit,
      'abgeschlossen' => WartungStatus.abgeschlossen,
      _ => throw FormatException('Unbekannter Wartungsstatus: $wert'),
    };
  }
}

class Wartung {
  const Wartung({
    this.id,
    required this.kundenId,
    required this.bereichId,
    required this.technikerId,
    required this.titel,
    required this.beschreibung,
    required this.startDatum,
    required this.endDatum,
    this.status = WartungStatus.geplant,
    this.revision = 1,
  });

  final String? id;
  final String kundenId;
  final String bereichId;
  final String technikerId;
  final String titel;
  final String beschreibung;
  final DateTime startDatum;
  final DateTime endDatum;
  final WartungStatus status;
  final int revision;

  bool get istAbgeschlossen => status == WartungStatus.abgeschlossen;

  Wartung copyWith({
    String? id,
    String? kundenId,
    String? bereichId,
    String? technikerId,
    String? titel,
    String? beschreibung,
    DateTime? startDatum,
    DateTime? endDatum,
    WartungStatus? status,
    int? revision,
  }) {
    return Wartung(
      id: id ?? this.id,
      kundenId: kundenId ?? this.kundenId,
      bereichId: bereichId ?? this.bereichId,
      technikerId: technikerId ?? this.technikerId,
      titel: titel ?? this.titel,
      beschreibung: beschreibung ?? this.beschreibung,
      startDatum: startDatum ?? this.startDatum,
      endDatum: endDatum ?? this.endDatum,
      status: status ?? this.status,
      revision: revision ?? this.revision,
    );
  }
}
