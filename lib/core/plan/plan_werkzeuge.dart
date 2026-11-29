// Eingebaute Werkzeuge des Plan-Editors (unabhängig von Backend-Vorlagen).

/// Art-Marker für Pfeil-Elemente in `PlanElement.eigenschaften`.
const String planPfeilArt = 'pfeil';

/// Standardgröße beim Platzieren eines Pfeils.
const double planPfeilBreite = 240;
const double planPfeilHoehe = 40;

/// Geometrie eines Pfeils (Linie + offene Pfeilspitze), normalisiert 0..1.
const Map<String, dynamic> planPfeilGeometrie = {
  'primitive': [
    {'typ': 'linie', 'x1': 0.02, 'y1': 0.75, 'x2': 0.96, 'y2': 0.75},
    {
      'typ': 'polylinie',
      'punkte': [
        {'x': 0.80, 'y': 0.58},
        {'x': 0.98, 'y': 0.75},
        {'x': 0.80, 'y': 0.92},
      ],
    },
  ],
};
