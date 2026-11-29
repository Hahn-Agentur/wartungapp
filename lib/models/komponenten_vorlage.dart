/// Typ eines benutzerdefinierten Felds einer Komponentenvorlage.
enum KomponentenFeldTyp {
  text('text', 'Text'),
  zahl('zahl', 'Zahl'),
  auswahl('auswahl', 'Auswahl');

  const KomponentenFeldTyp(this.schluessel, this.anzeige);

  final String schluessel;
  final String anzeige;

  static KomponentenFeldTyp ausSchluessel(String? wert) {
    for (final typ in values) {
      if (typ.schluessel == wert) return typ;
    }
    return KomponentenFeldTyp.text;
  }
}

/// Eine Felddefinition (Name + Typ + Musterwert) einer Komponentenvorlage.
class KomponentenFeld {
  const KomponentenFeld({
    this.id,
    required this.name,
    this.typ = KomponentenFeldTyp.text,
    this.optionen = const [],
    this.muster = '',
  });

  final String? id;
  final String name;
  final KomponentenFeldTyp typ;

  /// Nur bei [KomponentenFeldTyp.auswahl] relevant.
  final List<String> optionen;

  /// Musterwert, der beim Übernehmen in eine Komponente vorbefüllt wird.
  final String muster;

  KomponentenFeld copyWith({
    String? id,
    String? name,
    KomponentenFeldTyp? typ,
    List<String>? optionen,
    String? muster,
  }) {
    return KomponentenFeld(
      id: id ?? this.id,
      name: name ?? this.name,
      typ: typ ?? this.typ,
      optionen: optionen ?? this.optionen,
      muster: muster ?? this.muster,
    );
  }
}

/// Vorlage für eine Anlagenkomponente (z. B. „Antriebswelle") mit frei
/// definierbaren Feldern.
class KomponentenVorlage {
  const KomponentenVorlage({
    this.id,
    required this.name,
    this.beschreibung = '',
    this.revision = 1,
    this.felder = const [],
  });

  final String? id;
  final String name;
  final String beschreibung;
  final int revision;
  final List<KomponentenFeld> felder;

  KomponentenVorlage copyWith({
    String? id,
    String? name,
    String? beschreibung,
    int? revision,
    List<KomponentenFeld>? felder,
  }) {
    return KomponentenVorlage(
      id: id ?? this.id,
      name: name ?? this.name,
      beschreibung: beschreibung ?? this.beschreibung,
      revision: revision ?? this.revision,
      felder: felder ?? this.felder,
    );
  }
}
