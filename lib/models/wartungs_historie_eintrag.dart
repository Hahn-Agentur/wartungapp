class WartungsHistorieEintrag {
  const WartungsHistorieEintrag({
    required this.id,
    required this.kundenId,
    required this.bereichId,
    required this.anlageId,
    this.elementId,
    this.wartungId,
    this.komponenteId,
    required this.alterStatus,
    required this.neuerStatus,
    this.technikerId,
    this.technikerName,
    required this.bemerkung,
    this.ereignetAm,
    this.erstelltAm,
    this.clientEreignisId,
    required this.kundeName,
    required this.bereichName,
    required this.anlageName,
    required this.elementBezeichnung,
    required this.komponenteName,
    required this.komponenteNummer,
  });

  final String id;
  final String kundenId;
  final String bereichId;
  final String anlageId;
  final String? elementId;
  final String? wartungId;
  final String? komponenteId;
  final String alterStatus;
  final String neuerStatus;
  final String? technikerId;
  final String? technikerName;
  final String bemerkung;
  final DateTime? ereignetAm;
  final DateTime? erstelltAm;
  final String? clientEreignisId;
  final String kundeName;
  final String bereichName;
  final String anlageName;
  final String elementBezeichnung;
  final String komponenteName;
  final String komponenteNummer;
}
