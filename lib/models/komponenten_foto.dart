class KomponentenFoto {
  const KomponentenFoto({
    this.id,
    required this.komponenteId,
    this.serverFotoId,
    required this.pfad,
    required this.beschreibung,
    required this.mimeTyp,
    this.aufgenommenAm,
  });

  /// Lokale Datenbank-ID.
  final int? id;
  final String komponenteId;

  /// Server-ID, sobald das Foto später hochgeladen wurde.
  final String? serverFotoId;
  final String pfad;
  final String beschreibung;
  final String mimeTyp;
  final DateTime? aufgenommenAm;

  KomponentenFoto copyWith({
    int? id,
    String? komponenteId,
    String? serverFotoId,
    String? pfad,
    String? beschreibung,
    String? mimeTyp,
    DateTime? aufgenommenAm,
  }) {
    return KomponentenFoto(
      id: id ?? this.id,
      komponenteId: komponenteId ?? this.komponenteId,
      serverFotoId: serverFotoId ?? this.serverFotoId,
      pfad: pfad ?? this.pfad,
      beschreibung: beschreibung ?? this.beschreibung,
      mimeTyp: mimeTyp ?? this.mimeTyp,
      aufgenommenAm: aufgenommenAm ?? this.aufgenommenAm,
    );
  }
}
