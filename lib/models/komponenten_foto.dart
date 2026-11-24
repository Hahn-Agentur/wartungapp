class KomponentenFoto {
  const KomponentenFoto({
    this.id,
    required this.komponenteId,
    this.serverFotoId,
    this.clientFotoId,
    required this.pfad,
    required this.beschreibung,
    required this.mimeTyp,
    this.aufgenommenAm,
  });

  /// Lokale Datenbank-ID.
  final int? id;
  final String komponenteId;

  /// Server-ID, sobald das Foto hochgeladen wurde.
  final String? serverFotoId;

  /// Stabile ID für den idempotenten Upload.
  final String? clientFotoId;
  final String pfad;
  final String beschreibung;
  final String mimeTyp;
  final DateTime? aufgenommenAm;

  KomponentenFoto copyWith({
    int? id,
    String? komponenteId,
    String? serverFotoId,
    String? clientFotoId,
    String? pfad,
    String? beschreibung,
    String? mimeTyp,
    DateTime? aufgenommenAm,
  }) {
    return KomponentenFoto(
      id: id ?? this.id,
      komponenteId: komponenteId ?? this.komponenteId,
      serverFotoId: serverFotoId ?? this.serverFotoId,
      clientFotoId: clientFotoId ?? this.clientFotoId,
      pfad: pfad ?? this.pfad,
      beschreibung: beschreibung ?? this.beschreibung,
      mimeTyp: mimeTyp ?? this.mimeTyp,
      aufgenommenAm: aufgenommenAm ?? this.aufgenommenAm,
    );
  }
}
