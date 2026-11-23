import 'anlagen_komponente.dart';
import 'komponenten_status.dart';

class Anlage {
  const Anlage({
    this.id,
    this.bereicheId,
    required this.name,
    required this.nummer,
    required this.typ,
    required this.beschreibung,
    this.revision = 1,
    this.fotoPfad,
    this.komponenten = const [],
  });

  final String? id;
  final String? bereicheId;
  final String name;
  final String nummer;
  final String typ;
  final String beschreibung;
  final int revision;
  final String? fotoPfad;
  final List<AnlagenKomponente> komponenten;

  bool get hatKomponenten => komponenten.isNotEmpty;

  /// Gesamtstatus oder `null`, wenn die Anlage noch keine Komponenten hat.
  ///
  /// So wird keine positive Bewertung erfunden, solange keine Prüfung
  /// möglich ist.
  KomponentenStatus? get gesamtStatusOderNull =>
      hatKomponenten ? gesamtStatus : null;

  KomponentenStatus get gesamtStatus {
    if (komponenten.any((k) => k.status == KomponentenStatus.nichtInOrdnung)) {
      return KomponentenStatus.nichtInOrdnung;
    }

    if (komponenten.any((k) => k.status == KomponentenStatus.inBeobachtung)) {
      return KomponentenStatus.inBeobachtung;
    }

    return KomponentenStatus.inOrdnung;
  }

  Anlage copyWith({
    String? id,
    String? bereicheId,
    String? name,
    String? nummer,
    String? typ,
    String? beschreibung,
    int? revision,
    String? fotoPfad,
    List<AnlagenKomponente>? komponenten,
  }) {
    return Anlage(
      id: id ?? this.id,
      bereicheId: bereicheId ?? this.bereicheId,
      name: name ?? this.name,
      nummer: nummer ?? this.nummer,
      typ: typ ?? this.typ,
      beschreibung: beschreibung ?? this.beschreibung,
      revision: revision ?? this.revision,
      fotoPfad: fotoPfad ?? this.fotoPfad,
      komponenten: komponenten ?? this.komponenten,
    );
  }

  Anlage ohneFoto() {
    return Anlage(
      id: id,
      bereicheId: bereicheId,
      name: name,
      nummer: nummer,
      typ: typ,
      beschreibung: beschreibung,
      revision: revision,
      komponenten: komponenten,
    );
  }
}
