import 'anlage.dart';

class Bereich {
  const Bereich({
    this.id,
    this.kundenId,
    required this.name,
    required this.beschreibung,
    this.revision = 1,
    this.anlagen = const [],
  });

  final String? id;
  final String? kundenId;
  final String name;
  final String beschreibung;
  final int revision;
  final List<Anlage> anlagen;

  Bereich copyWith({
    String? id,
    String? kundenId,
    String? name,
    String? beschreibung,
    int? revision,
    List<Anlage>? anlagen,
  }) {
    return Bereich(
      id: id ?? this.id,
      kundenId: kundenId ?? this.kundenId,
      name: name ?? this.name,
      beschreibung: beschreibung ?? this.beschreibung,
      revision: revision ?? this.revision,
      anlagen: anlagen ?? this.anlagen,
    );
  }
}
