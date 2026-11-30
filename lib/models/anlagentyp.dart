class AnlagentypKomponente {
  const AnlagentypKomponente({
    this.id,
    required this.name,
    this.nummer = '',
    this.stueckzahl = 1,
    this.beschreibung = '',
    this.eigenschaften = const {},
  });

  final String? id;
  final String name;
  final String nummer;
  final int stueckzahl;
  final String beschreibung;

  /// Aus einer Komponentenvorlage übernommene Felder (Name → Musterwert).
  final Map<String, dynamic> eigenschaften;

  AnlagentypKomponente copyWith({
    String? id,
    String? name,
    String? nummer,
    int? stueckzahl,
    String? beschreibung,
    Map<String, dynamic>? eigenschaften,
  }) {
    return AnlagentypKomponente(
      id: id ?? this.id,
      name: name ?? this.name,
      nummer: nummer ?? this.nummer,
      stueckzahl: stueckzahl ?? this.stueckzahl,
      beschreibung: beschreibung ?? this.beschreibung,
      eigenschaften: eigenschaften ?? this.eigenschaften,
    );
  }
}

class Anlagentyp {
  const Anlagentyp({
    this.id,
    required this.name,
    this.beschreibung = '',
    this.vorlageId,
    this.revision = 1,
    this.komponenten = const [],
  });

  final String? id;
  final String name;
  final String beschreibung;

  /// Optionale Verknüpfung zu einer Anlagenvorlage (Plan-Symbol).
  final String? vorlageId;
  final int revision;
  final List<AnlagentypKomponente> komponenten;

  Anlagentyp copyWith({
    String? id,
    String? name,
    String? beschreibung,
    String? vorlageId,
    int? revision,
    List<AnlagentypKomponente>? komponenten,
  }) {
    return Anlagentyp(
      id: id ?? this.id,
      name: name ?? this.name,
      beschreibung: beschreibung ?? this.beschreibung,
      vorlageId: vorlageId ?? this.vorlageId,
      revision: revision ?? this.revision,
      komponenten: komponenten ?? this.komponenten,
    );
  }
}
