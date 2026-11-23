import 'bereich.dart';

class Kunde {
  const Kunde({
    this.id,
    required this.name,
    required this.nummer,
    required this.adresse,
    required this.ansprechpartner,
    required this.telefon,
    required this.email,
    this.revision = 1,
    this.bereiche = const [],
  });

  final String? id;
  final String name;
  final String nummer;
  final String adresse;
  final String ansprechpartner;
  final String telefon;
  final String email;
  final int revision;
  final List<Bereich> bereiche;

  Kunde copyWith({
    String? id,
    String? name,
    String? nummer,
    String? adresse,
    String? ansprechpartner,
    String? telefon,
    String? email,
    int? revision,
    List<Bereich>? bereiche,
  }) {
    return Kunde(
      id: id ?? this.id,
      name: name ?? this.name,
      nummer: nummer ?? this.nummer,
      adresse: adresse ?? this.adresse,
      ansprechpartner: ansprechpartner ?? this.ansprechpartner,
      telefon: telefon ?? this.telefon,
      email: email ?? this.email,
      revision: revision ?? this.revision,
      bereiche: bereiche ?? this.bereiche,
    );
  }
}
