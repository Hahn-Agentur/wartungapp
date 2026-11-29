import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/anlage.dart';
import '../../models/anlagenplan.dart';
import '../../models/plan_element.dart';
import '../status_anzeige.dart';
import 'plan_pfeil.dart';
import 'plan_symbol_painter.dart';

class PlanCanvas extends StatelessWidget {
  const PlanCanvas({
    super.key,
    required this.plan,
    required this.elemente,
    required this.anlagen,
    required this.onAnlageOeffnen,
    this.rasterAnzeigen = false,
  });

  final Anlagenplan plan;
  final List<PlanElement> elemente;
  final Map<String, Anlage> anlagen;
  final void Function(Anlage anlage) onAnlageOeffnen;
  final bool rasterAnzeigen;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final verhaeltnis = plan.breite / plan.hoehe;
        var breite = constraints.maxWidth;
        var hoehe = breite / verhaeltnis;

        if (hoehe > constraints.maxHeight) {
          hoehe = constraints.maxHeight;
          breite = hoehe * verhaeltnis;
        }

        if (breite <= 0 || hoehe <= 0) {
          return const SizedBox.shrink();
        }

        final sx = breite / plan.breite;
        final sy = hoehe / plan.hoehe;

        return Center(
          child: RepaintBoundary(
            child: Container(
              width: breite,
              height: hoehe,
              color: Colors.white,
              child: ClipRect(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: PlanGridPainter(
                          plan: plan,
                          sx: sx,
                          sy: sy,
                          rasterAnzeigen: rasterAnzeigen,
                        ),
                      ),
                    ),
                    for (final element in elemente)
                      Positioned(
                        left: element.x * sx,
                        top: element.y * sy,
                        width: element.breite * sx,
                        height: element.hoehe * sy,
                        child: Transform.rotate(
                          angle: element.rotation * math.pi / 180,
                          child: _PlanElementAnsicht(
                            element: element,
                            anlage: anlagen[element.anlagenId],
                            onOeffnen: onAnlageOeffnen,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PlanElementAnsicht extends StatelessWidget {
  const _PlanElementAnsicht({
    required this.element,
    required this.anlage,
    required this.onOeffnen,
  });

  final PlanElement element;
  final Anlage? anlage;
  final void Function(Anlage anlage) onOeffnen;

  @override
  Widget build(BuildContext context) {
    final status = anlage?.gesamtStatusOderNull;
    final farbe = status == null ? Colors.grey : statusFarbe(status);
    final istPfeil = element.istPfeil;
    final beschriftung = istPfeil
        ? element.bezeichnung
        : (anlage?.nummer ?? 'Entwurf');
    final tooltip = istPfeil
        ? (element.bezeichnung.isEmpty ? 'Pfeil' : element.bezeichnung)
        : anlage == null
        ? 'Entwurf – noch nicht mit einer Anlage verknüpft'
        : '${anlage!.name} • ${anlage!.nummer}';

    if (istPfeil) {
      return Tooltip(
        message: tooltip,
        child: PlanPfeilDarstellung(
          geometrie: element.geometrie,
          beschriftung: beschriftung,
          farbe: Colors.blueGrey,
          umgekehrt: element.istUmgekehrt,
        ),
      );
    }

    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: anlage == null ? null : () => onOeffnen(anlage!),
        child: Container(
          decoration: BoxDecoration(
            color: farbe.withValues(alpha: 0.08),
            border: Border.all(
              color: anlage == null ? Colors.grey : farbe,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Padding(
                padding: const EdgeInsets.all(4),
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
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  color: Colors.white.withValues(alpha: 0.85),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      beschriftung,
                      maxLines: 1,
                      style: const TextStyle(
                        color: Colors.black87,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PlanGridPainter extends CustomPainter {
  const PlanGridPainter({
    required this.plan,
    required this.sx,
    required this.sy,
    required this.rasterAnzeigen,
  });

  final Anlagenplan plan;
  final double sx;
  final double sy;
  final bool rasterAnzeigen;

  @override
  void paint(Canvas canvas, Size size) {
    final raster = plan.raster;

    if (rasterAnzeigen && raster > 0) {
      final fein = Paint()
        ..color = Colors.blueGrey.withValues(alpha: 0.08)
        ..strokeWidth = 0.5;
      final grob = Paint()
        ..color = Colors.blueGrey.withValues(alpha: 0.18)
        ..strokeWidth = 1;

      var index = 0;
      for (var x = 0.0; x <= plan.breite + 0.001; x += raster, index++) {
        final paint = index % 5 == 0 ? grob : fein;
        final px = x * sx;
        canvas.drawLine(Offset(px, 0), Offset(px, size.height), paint);
      }

      index = 0;
      for (var y = 0.0; y <= plan.hoehe + 0.001; y += raster, index++) {
        final paint = index % 5 == 0 ? grob : fein;
        final py = y * sy;
        canvas.drawLine(Offset(0, py), Offset(size.width, py), paint);
      }
    }

    final rahmen = Paint()
      ..color = Colors.blueGrey.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    canvas.drawRect(Offset.zero & size, rahmen);
  }

  @override
  bool shouldRepaint(PlanGridPainter oldDelegate) {
    return plan.raster != oldDelegate.plan.raster ||
        plan.breite != oldDelegate.plan.breite ||
        plan.hoehe != oldDelegate.plan.hoehe ||
        sx != oldDelegate.sx ||
        sy != oldDelegate.sy ||
        rasterAnzeigen != oldDelegate.rasterAnzeigen;
  }
}
