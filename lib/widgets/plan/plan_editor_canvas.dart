import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/plan/plan_transforms.dart';
import '../../models/anlage.dart';
import '../../models/anlagenplan.dart';
import '../../models/plan_element.dart';
import '../status_anzeige.dart';
import 'plan_canvas.dart';
import 'plan_pfeil.dart';
import 'plan_symbol_painter.dart';

class PlanEditorCanvas extends StatefulWidget {
  const PlanEditorCanvas({
    super.key,
    required this.plan,
    required this.elemente,
    required this.anlagen,
    required this.ausgewaehltLokalId,
    required this.onFlaecheTipp,
    required this.onElementAuswaehlen,
    required this.onElementDragStart,
    required this.onElementVerschoben,
    this.rasterAnzeigen = true,
    this.ausrichten = true,
  });

  final Anlagenplan plan;
  final List<PlanElement> elemente;
  final Map<String, Anlage> anlagen;
  final String? ausgewaehltLokalId;
  final void Function(Offset position) onFlaecheTipp;
  final void Function(String lokalId) onElementAuswaehlen;
  final void Function(String lokalId) onElementDragStart;
  final void Function(String lokalId, double x, double y) onElementVerschoben;
  final bool rasterAnzeigen;

  /// Ob beim Ziehen an Hilfslinien ausgerichtet wird.
  final bool ausrichten;

  @override
  State<PlanEditorCanvas> createState() => _PlanEditorCanvasState();
}

class _PlanEditorCanvasState extends State<PlanEditorCanvas> {
  String? _dragLokalId;
  double? _dragX;
  double? _dragY;
  double? _rohX;
  double? _rohY;
  AusrichtungsReferenzen? _referenzen;

  List<double> _hilfslinienX = const [];
  List<double> _hilfslinienY = const [];

  PlanElement? _elementMitLokalId(String lokalId) {
    for (final element in widget.elemente) {
      if (element.lokalId == lokalId) return element;
    }

    return null;
  }

  void _dragStart(String lokalId) {
    final element = _elementMitLokalId(lokalId);
    if (element == null) return;

    _dragLokalId = lokalId;
    _dragX = element.x;
    _dragY = element.y;
    _rohX = element.x;
    _rohY = element.y;
    _referenzen = vorbereiten(
      andere: widget.elemente,
      plan: widget.plan,
      ausschluss: lokalId,
    );

    widget.onElementDragStart(lokalId);
    setState(() {});
  }

  void _dragUpdate(String lokalId, double dx, double dy) {
    final element = _elementMitLokalId(lokalId);
    final referenzen = _referenzen;

    if (element == null) return;
    if (_rohX == null || _rohY == null) return;

    final rohX = _rohX! + dx;
    final rohY = _rohY! + dy;

    _rohX = rohX;
    _rohY = rohY;

    final maxX = (widget.plan.breite - element.breite)
        .clamp(0.0, widget.plan.breite)
        .toDouble();
    final maxY = (widget.plan.hoehe - element.hoehe)
        .clamp(0.0, widget.plan.hoehe)
        .toDouble();

    if (!widget.ausrichten || referenzen == null) {
      setState(() {
        _dragX = rohX.clamp(0.0, maxX).toDouble();
        _dragY = rohY.clamp(0.0, maxY).toDouble();
        _hilfslinienX = const [];
        _hilfslinienY = const [];
      });
      return;
    }

    final ausrichtung = mitAusrichtung(
      element: element,
      neuesX: rohX,
      neuesY: rohY,
      andere: widget.elemente,
      plan: widget.plan,
      referenzen: referenzen,
      schwelle: 5,
    );

    setState(() {
      _dragX = ausrichtung.x;
      _dragY = ausrichtung.y;
      _hilfslinienX = ausrichtung.hilfslinienX;
      _hilfslinienY = ausrichtung.hilfslinienY;
    });
  }

  void _dragEnd(String lokalId) {
    final x = _dragX;
    final y = _dragY;

    _dragLokalId = null;
    _dragX = null;
    _dragY = null;
    _rohX = null;
    _rohY = null;
    _referenzen = null;

    setState(() {
      _hilfslinienX = const [];
      _hilfslinienY = const [];
    });

    if (x != null && y != null) {
      widget.onElementVerschoben(lokalId, x, y);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final verhaeltnis = widget.plan.breite / widget.plan.hoehe;
        var breite = constraints.maxWidth;
        var hoehe = breite / verhaeltnis;

        if (hoehe > constraints.maxHeight) {
          hoehe = constraints.maxHeight;
          breite = hoehe * verhaeltnis;
        }

        if (breite <= 0 || hoehe <= 0) {
          return const SizedBox.shrink();
        }

        final sx = breite / widget.plan.breite;
        final sy = hoehe / widget.plan.hoehe;

        return Center(
          child: RepaintBoundary(
            child: Container(
              width: breite,
              height: hoehe,
              color: Colors.white,
              child: ClipRect(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (details) {
                    final position = details.localPosition;
                    widget.onFlaecheTipp(
                      Offset(position.dx / sx, position.dy / sy),
                    );
                  },
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: PlanGridPainter(
                            plan: widget.plan,
                            sx: sx,
                            sy: sy,
                            rasterAnzeigen: widget.rasterAnzeigen,
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: CustomPaint(
                          painter: PlanGuidesPainter(
                            hilfslinienX: _hilfslinienX,
                            hilfslinienY: _hilfslinienY,
                            sx: sx,
                            sy: sy,
                          ),
                        ),
                      ),
                      for (final element in widget.elemente)
                        Positioned(
                          left:
                              _dragLokalId == element.lokalId && _dragX != null
                              ? _dragX! * sx
                              : element.x * sx,
                          top: _dragLokalId == element.lokalId && _dragY != null
                              ? _dragY! * sy
                              : element.y * sy,
                          width: element.breite * sx,
                          height: element.hoehe * sy,
                          child: _EditierbaresElement(
                            element: element,
                            anlage: widget.anlagen[element.anlagenId],
                            rotation: element.rotation,
                            ausgewaehlt:
                                element.lokalId == widget.ausgewaehltLokalId,
                            onAuswaehlen: widget.onElementAuswaehlen,
                            onDragStart: _dragStart,
                            onDragUpdate: (dx, dy) =>
                                _dragUpdate(element.lokalId, dx / sx, dy / sy),
                            onDragEnd: _dragEnd,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class PlanGuidesPainter extends CustomPainter {
  const PlanGuidesPainter({
    required this.hilfslinienX,
    required this.hilfslinienY,
    required this.sx,
    required this.sy,
  });

  final List<double> hilfslinienX;
  final List<double> hilfslinienY;
  final double sx;
  final double sy;

  @override
  void paint(Canvas canvas, Size size) {
    final farbe = const Color(0xFF2563EB).withValues(alpha: 0.45);
    final strich = Paint()
      ..color = farbe
      ..strokeWidth = 1.0;

    for (final x in hilfslinienX) {
      _gestrichelteLinie(
        canvas,
        Offset(x * sx, 0),
        Offset(x * sx, size.height),
        strich,
      );
    }

    for (final y in hilfslinienY) {
      _gestrichelteLinie(
        canvas,
        Offset(0, y * sy),
        Offset(size.width, y * sy),
        strich,
      );
    }
  }

  void _gestrichelteLinie(
    Canvas canvas,
    Offset start,
    Offset ende,
    Paint paint,
  ) {
    const strichLaenge = 8.0;
    const luecke = 5.0;

    final gesamt = (ende - start).distance;

    if (gesamt == 0) return;

    final richtung = (ende - start) / gesamt;
    var position = 0.0;

    while (position < gesamt) {
      final bis = (position + strichLaenge).clamp(0.0, gesamt);
      canvas.drawLine(
        start + richtung * position,
        start + richtung * bis,
        paint,
      );
      position = bis + luecke;
    }
  }

  @override
  bool shouldRepaint(PlanGuidesPainter oldDelegate) {
    return hilfslinienX != oldDelegate.hilfslinienX ||
        hilfslinienY != oldDelegate.hilfslinienY ||
        sx != oldDelegate.sx ||
        sy != oldDelegate.sy;
  }
}

class _EditierbaresElement extends StatelessWidget {
  const _EditierbaresElement({
    required this.element,
    required this.anlage,
    required this.rotation,
    required this.ausgewaehlt,
    required this.onAuswaehlen,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
  });

  final PlanElement element;
  final Anlage? anlage;
  final double rotation;
  final bool ausgewaehlt;
  final void Function(String lokalId) onAuswaehlen;
  final void Function(String lokalId) onDragStart;
  final void Function(double dx, double dy) onDragUpdate;
  final void Function(String lokalId) onDragEnd;

  @override
  Widget build(BuildContext context) {
    final status = anlage?.gesamtStatusOderNull;
    final farbe = status == null ? Colors.grey : statusFarbe(status);
    final istPfeil = element.istPfeil;
    final beschriftung = istPfeil
        ? element.bezeichnung
        : (anlage?.nummer ?? 'Entwurf');
    final rahmenfarbe = ausgewaehlt ? Colors.blue : farbe;

    return MouseRegion(
      cursor: SystemMouseCursors.move,
      child: GestureDetector(
        key: ValueKey('plan-element-${element.lokalId}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => onAuswaehlen(element.lokalId),
        onPanStart: (_) => onDragStart(element.lokalId),
        onPanUpdate: (details) =>
            onDragUpdate(details.delta.dx, details.delta.dy),
        onPanEnd: (_) => onDragEnd(element.lokalId),
        child: Transform.rotate(
          angle: rotation * math.pi / 180,
          child: istPfeil
              ? PlanPfeilDarstellung(
                  geometrie: element.geometrie,
                  beschriftung: beschriftung,
                  farbe: ausgewaehlt ? Colors.blue : Colors.blueGrey,
                  ausgewaehlt: ausgewaehlt,
                  umgekehrt: element.istUmgekehrt,
                )
              : Container(
                  decoration: BoxDecoration(
                    color: farbe.withValues(alpha: 0.08),
                    border: Border.all(
                      color: rahmenfarbe,
                      width: ausgewaehlt ? 3 : 2,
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
      ),
    );
  }
}
