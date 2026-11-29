import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../models/bericht.dart';
import 'plan/plan_pfeil.dart';
import 'plan/plan_symbol_painter.dart';
import 'status_anzeige.dart';

class BerichtPlan extends StatelessWidget {
  const BerichtPlan({
    super.key,
    required this.breite,
    required this.hoehe,
    required this.elemente,
  });

  final double breite;
  final double hoehe;
  final List<BerichtPlanElement> elemente;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: breite / hoehe,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final sx = constraints.maxWidth / breite;
          final sy = constraints.maxHeight / hoehe;

          return Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: Colors.blueGrey.withValues(alpha: 0.4)),
            ),
            child: ClipRect(
              child: Stack(
                children: [
                  for (final element in elemente)
                    Positioned(
                      left: element.x * sx,
                      top: element.y * sy,
                      width: element.breite * sx,
                      height: element.hoehe * sy,
                      child: Transform.rotate(
                        angle: element.rotation * math.pi / 180,
                        child: _BerichtElement(element: element),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BerichtElement extends StatelessWidget {
  const _BerichtElement({required this.element});

  final BerichtPlanElement element;

  @override
  Widget build(BuildContext context) {
    final status = komponentenStatusAusApi(element.anlagenStatus);
    final farbe = status == null ? Colors.grey : statusFarbe(status);

    if (element.istPfeil) {
      return PlanPfeilDarstellung(
        geometrie: element.geometrie,
        beschriftung: element.bezeichnung,
        farbe: Colors.blueGrey,
        umgekehrt: element.umgekehrt,
        schriftgroesse: 10,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: farbe.withValues(alpha: 0.08),
        border: Border.all(color: farbe, width: 1.5),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Padding(
            padding: const EdgeInsets.all(3),
            child: CustomPaint(
              painter: PlanSymbolPainter(
                geometrie: element.geometrie,
                farbe: farbe,
              ),
            ),
          ),
          Positioned(
            left: 2,
            right: 2,
            bottom: 1,
            child: Container(
              color: Colors.white.withValues(alpha: 0.85),
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  element.anlagenNummer,
                  maxLines: 1,
                  style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
