class Anlagenplan {
  const Anlagenplan({
    this.id,
    this.bereichId,
    required this.name,
    this.breite = 420,
    this.hoehe = 297,
    this.raster = 10,
    this.revision = 1,
  });

  final String? id;
  final String? bereichId;
  final String name;

  /// A3-Querformat in abstrakten Rastereinheiten.
  final double breite;
  final double hoehe;
  final double raster;
  final int revision;

  double get seitenverhaeltnis => breite / hoehe;

  Anlagenplan copyWith({
    String? id,
    String? bereichId,
    String? name,
    double? breite,
    double? hoehe,
    double? raster,
    int? revision,
  }) {
    return Anlagenplan(
      id: id ?? this.id,
      bereichId: bereichId ?? this.bereichId,
      name: name ?? this.name,
      breite: breite ?? this.breite,
      hoehe: hoehe ?? this.hoehe,
      raster: raster ?? this.raster,
      revision: revision ?? this.revision,
    );
  }
}
