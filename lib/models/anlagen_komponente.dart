import 'komponenten_foto.dart';
import 'komponenten_status.dart';

class AnlagenKomponente {
  const AnlagenKomponente({
    this.id,
    this.anlagenId,
    required this.name,
    required this.nummer,
    this.stueckzahl = 1,
    required this.beschreibung,
    this.status = KomponentenStatus.inOrdnung,
    this.revision = 1,
    this.erstelltVon,
    this.fotos = const [],
    this.eigenschaften = const {},
  });

  final String? id;
  final String? anlagenId;
  final String name;
  final String nummer;
  final int stueckzahl;
  final String beschreibung;
  final KomponentenStatus status;
  final int revision;

  /// Benutzer-ID des Erstellers, sofern bekannt.
  final String? erstelltVon;

  /// Lokale Fotoanhänge.
  final List<KomponentenFoto> fotos;

  /// Benutzerdefinierte Werte (aus einer Komponentenvorlage).
  final Map<String, dynamic> eigenschaften;

  AnlagenKomponente copyWith({
    String? id,
    String? anlagenId,
    String? name,
    String? nummer,
    int? stueckzahl,
    String? beschreibung,
    KomponentenStatus? status,
    int? revision,
    String? erstelltVon,
    List<KomponentenFoto>? fotos,
    Map<String, dynamic>? eigenschaften,
  }) {
    return AnlagenKomponente(
      id: id ?? this.id,
      anlagenId: anlagenId ?? this.anlagenId,
      name: name ?? this.name,
      nummer: nummer ?? this.nummer,
      stueckzahl: stueckzahl ?? this.stueckzahl,
      beschreibung: beschreibung ?? this.beschreibung,
      status: status ?? this.status,
      revision: revision ?? this.revision,
      erstelltVon: erstelltVon ?? this.erstelltVon,
      fotos: fotos ?? this.fotos,
      eigenschaften: eigenschaften ?? this.eigenschaften,
    );
  }
}
