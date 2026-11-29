import 'package:material_ui/material_ui.dart';

import 'plan_symbol_painter.dart';

/// Stellt ein Pfeil-Werkzeug (Pfeil + Beschriftung) ohne Box-Rahmen dar.
///
/// Wird in der Editor-Leinwand, der Anlagenplan-Ansicht und im Bericht
/// verwendet, damit der Pfeil überall gleich aussieht.
class PlanPfeilDarstellung extends StatelessWidget {
  const PlanPfeilDarstellung({
    super.key,
    required this.geometrie,
    required this.beschriftung,
    required this.farbe,
    this.ausgewaehlt = false,
    this.umgekehrt = false,
    this.schriftgroesse = 12,
  });

  final Map<String, dynamic> geometrie;
  final String beschriftung;
  final Color farbe;
  final bool ausgewaehlt;

  /// Spiegelt den Pfeil horizontal (zeigt nach links); der Text bleibt aufrecht.
  final bool umgekehrt;
  final double schriftgroesse;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Transform(
          alignment: Alignment.center,
          transform: Matrix4.diagonal3Values(umgekehrt ? -1.0 : 1.0, 1.0, 1.0),
          child: CustomPaint(
            painter: PlanSymbolPainter(geometrie: geometrie, farbe: farbe),
          ),
        ),
        if (beschriftung.isNotEmpty)
          Positioned.fill(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.only(top: 2, left: 4, right: 4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    beschriftung,
                    maxLines: 1,
                    style: TextStyle(
                      color: Colors.black87,
                      fontSize: schriftgroesse,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (ausgewaehlt)
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.blue, width: 1.5),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
      ],
    );
  }
}
