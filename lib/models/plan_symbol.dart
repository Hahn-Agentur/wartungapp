class PlanSymbol {
  const PlanSymbol({
    this.id,
    this.schluessel,
    required this.name,
    this.kategorie = 'allgemein',
    this.geometrie = const {},
    this.standardBreite = 100,
    this.standardHoehe = 100,
    this.empfohlenerAnlagentyp,
    this.version = 1,
    this.revision = 1,
  });

  final String? id;
  final String? schluessel;
  final String name;
  final String kategorie;
  final Map<String, dynamic> geometrie;
  final double standardBreite;
  final double standardHoehe;
  final String? empfohlenerAnlagentyp;
  final int version;
  final int revision;

  PlanSymbol copyWith({
    String? id,
    String? schluessel,
    String? name,
    String? kategorie,
    Map<String, dynamic>? geometrie,
    double? standardBreite,
    double? standardHoehe,
    String? empfohlenerAnlagentyp,
    int? version,
    int? revision,
  }) {
    return PlanSymbol(
      id: id ?? this.id,
      schluessel: schluessel ?? this.schluessel,
      name: name ?? this.name,
      kategorie: kategorie ?? this.kategorie,
      geometrie: geometrie ?? this.geometrie,
      standardBreite: standardBreite ?? this.standardBreite,
      standardHoehe: standardHoehe ?? this.standardHoehe,
      empfohlenerAnlagentyp:
          empfohlenerAnlagentyp ?? this.empfohlenerAnlagentyp,
      version: version ?? this.version,
      revision: revision ?? this.revision,
    );
  }
}
