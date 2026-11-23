import 'package:material_ui/material_ui.dart';

/// Zeichnet die normalisierten Vektor-Primitive einer Anlagenvorlage.
class PlanSymbolPainter extends CustomPainter {
  const PlanSymbolPainter({required this.geometrie, required this.farbe});

  final Map<String, dynamic> geometrie;
  final Color farbe;

  @override
  void paint(Canvas canvas, Size size) {
    final primitive = geometrie['primitive'];

    if (primitive is! List) {
      _zeichneRechteck(canvas, size, 0.04, 0.08, 0.92, 0.84);
      return;
    }

    var gezeichnet = false;

    for (final eintrag in primitive) {
      if (eintrag is! Map) continue;

      switch (eintrag['typ']) {
        case 'rechteck':
          _zeichneRechteck(
            canvas,
            size,
            _zahl(eintrag['x'], 0),
            _zahl(eintrag['y'], 0),
            _zahl(eintrag['breite'], 1),
            _zahl(eintrag['hoehe'], 1),
          );
          gezeichnet = true;
        case 'kreis':
          _zeichneKreis(
            canvas,
            size,
            _zahl(eintrag['cx'], 0.5),
            _zahl(eintrag['cy'], 0.5),
            _zahl(eintrag['r'], 0.4),
          );
          gezeichnet = true;
        case 'linie':
          _zeichneLinie(
            canvas,
            size,
            _zahl(eintrag['x1'], 0),
            _zahl(eintrag['y1'], 0),
            _zahl(eintrag['x2'], 1),
            _zahl(eintrag['y2'], 1),
          );
          gezeichnet = true;
        case 'polylinie':
          final punkte = eintrag['punkte'];
          if (punkte is List && punkte.isNotEmpty) {
            _zeichnePolylinie(canvas, size, punkte);
            gezeichnet = true;
          }
      }
    }

    if (!gezeichnet) {
      _zeichneRechteck(canvas, size, 0.04, 0.08, 0.92, 0.84);
    }
  }

  Paint _strich(Size size) {
    return Paint()
      ..color = farbe
      ..style = PaintingStyle.stroke
      ..strokeWidth = (size.shortestSide * 0.035).clamp(1.0, 3.0).toDouble()
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
  }

  Paint _fuellung() {
    return Paint()
      ..color = farbe.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;
  }

  void _zeichneRechteck(
    Canvas canvas,
    Size size,
    double x,
    double y,
    double breite,
    double hoehe,
  ) {
    final rect = Rect.fromLTWH(
      x * size.width,
      y * size.height,
      breite * size.width,
      hoehe * size.height,
    );

    canvas.drawRect(rect, _fuellung());
    canvas.drawRect(rect, _strich(size));
  }

  void _zeichneKreis(Canvas canvas, Size size, double cx, double cy, double r) {
    final center = Offset(cx * size.width, cy * size.height);
    final radius = r * size.shortestSide;

    canvas.drawCircle(center, radius, _fuellung());
    canvas.drawCircle(center, radius, _strich(size));
  }

  void _zeichneLinie(
    Canvas canvas,
    Size size,
    double x1,
    double y1,
    double x2,
    double y2,
  ) {
    canvas.drawLine(
      Offset(x1 * size.width, y1 * size.height),
      Offset(x2 * size.width, y2 * size.height),
      _strich(size),
    );
  }

  void _zeichnePolylinie(Canvas canvas, Size size, List<dynamic> punkte) {
    final pfad = Path();
    var gestartet = false;

    for (final punkt in punkte) {
      if (punkt is! Map) continue;

      final x = _zahl(punkt['x'], 0) * size.width;
      final y = _zahl(punkt['y'], 0) * size.height;

      if (gestartet) {
        pfad.lineTo(x, y);
      } else {
        pfad.moveTo(x, y);
        gestartet = true;
      }
    }

    if (gestartet) {
      canvas.drawPath(pfad, _strich(size));
    }
  }

  double _zahl(Object? wert, double fallback) {
    if (wert is num) return wert.toDouble();
    return fallback;
  }

  @override
  bool shouldRepaint(PlanSymbolPainter oldDelegate) {
    return geometrie != oldDelegate.geometrie || farbe != oldDelegate.farbe;
  }
}
