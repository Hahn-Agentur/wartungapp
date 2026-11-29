import '../../models/anlagenplan.dart';
import '../../models/plan_element.dart';

class AusrichtungsErgebnis {
  const AusrichtungsErgebnis({
    required this.x,
    required this.y,
    required this.hilfslinienX,
    required this.hilfslinienY,
  });

  final double x;
  final double y;
  final List<double> hilfslinienX;
  final List<double> hilfslinienY;
}

class AusrichtungsReferenzen {
  const AusrichtungsReferenzen({required this.x, required this.y});

  final List<double> x;
  final List<double> y;
}

AusrichtungsReferenzen vorbereiten({
  required List<PlanElement> andere,
  required Anlagenplan plan,
  required String ausschluss,
}) {
  final x = <double>[0, plan.breite / 2, plan.breite];
  final y = <double>[0, plan.hoehe / 2, plan.hoehe];

  for (final other in andere) {
    if (other.lokalId == ausschluss) continue;

    x.addAll([other.x, other.x + other.breite / 2, other.x + other.breite]);
    y.addAll([other.y, other.y + other.hoehe / 2, other.y + other.hoehe]);
  }

  return AusrichtungsReferenzen(x: x, y: y);
}

PlanElement drehen(PlanElement element, double grad) {
  var rotation = (element.rotation + grad) % 360;

  if (rotation < 0) rotation += 360;

  return element.copyWith(rotation: rotation);
}

PlanElement skalieren(PlanElement element, double faktor, Anlagenplan plan) {
  final breite = (element.breite * faktor).clamp(10.0, plan.breite).toDouble();
  final hoehe = (element.hoehe * faktor).clamp(10.0, plan.hoehe).toDouble();

  final centerX = element.x + element.breite / 2;
  final centerY = element.y + element.hoehe / 2;

  final maxX = (plan.breite - breite).clamp(0.0, plan.breite).toDouble();
  final maxY = (plan.hoehe - hoehe).clamp(0.0, plan.hoehe).toDouble();

  final x = (centerX - breite / 2).clamp(0.0, maxX).toDouble();
  final y = (centerY - hoehe / 2).clamp(0.0, maxY).toDouble();

  return element.copyWith(breite: breite, hoehe: hoehe, x: x, y: y);
}

/// Ändert Breite/Höhe direkt (unabhängig), behält die Position (linke obere
/// Ecke) und klemmt alles auf die Planfläche.
PlanElement groesseAendern(
  PlanElement element, {
  required double breite,
  required double hoehe,
  required Anlagenplan plan,
}) {
  final neueBreite = breite.clamp(10.0, plan.breite).toDouble();
  final neueHoehe = hoehe.clamp(10.0, plan.hoehe).toDouble();

  final maxX = (plan.breite - neueBreite).clamp(0.0, plan.breite).toDouble();
  final maxY = (plan.hoehe - neueHoehe).clamp(0.0, plan.hoehe).toDouble();

  final x = element.x.clamp(0.0, maxX).toDouble();
  final y = element.y.clamp(0.0, maxY).toDouble();

  return element.copyWith(breite: neueBreite, hoehe: neueHoehe, x: x, y: y);
}

PlanElement kopieren(
  PlanElement element, {
  required String neueLokalId,
  required Anlagenplan plan,
}) {
  final maxX = (plan.breite - element.breite)
      .clamp(0.0, plan.breite)
      .toDouble();
  final maxY = (plan.hoehe - element.hoehe).clamp(0.0, plan.hoehe).toDouble();

  final x = (element.x + 12).clamp(0.0, maxX).toDouble();
  final y = (element.y + 12).clamp(0.0, maxY).toDouble();

  // Kopien starten ohne Anlagenverknüpfung, damit die Eindeutigkeit
  // (eine Anlage pro Plan) nicht verletzt wird. Die Beschriftung
  // (z. B. Pfeil-Text) wird beibehalten.
  return element.mitAnlagenId(null).copyWith(lokalId: neueLokalId, x: x, y: y);
}

AusrichtungsErgebnis mitAusrichtung({
  required PlanElement element,
  required double neuesX,
  required double neuesY,
  required List<PlanElement> andere,
  required Anlagenplan plan,
  double schwelle = 6,
  AusrichtungsReferenzen? referenzen,
}) {
  final xZiele = [neuesX, neuesX + element.breite / 2, neuesX + element.breite];
  final yZiele = [neuesY, neuesY + element.hoehe / 2, neuesY + element.hoehe];

  final refs =
      referenzen ??
      vorbereiten(andere: andere, plan: plan, ausschluss: element.lokalId);

  final xTreffer = _naechsteAusrichtung(xZiele, refs.x, schwelle);
  final yTreffer = _naechsteAusrichtung(yZiele, refs.y, schwelle);

  final maxX = (plan.breite - element.breite)
      .clamp(0.0, plan.breite)
      .toDouble();
  final maxY = (plan.hoehe - element.hoehe).clamp(0.0, plan.hoehe).toDouble();

  return AusrichtungsErgebnis(
    x: (neuesX + (xTreffer?.delta ?? 0)).clamp(0.0, maxX).toDouble(),
    y: (neuesY + (yTreffer?.delta ?? 0)).clamp(0.0, maxY).toDouble(),
    hilfslinienX: xTreffer == null ? const [] : [xTreffer.referenz],
    hilfslinienY: yTreffer == null ? const [] : [yTreffer.referenz],
  );
}

({double delta, double referenz})? _naechsteAusrichtung(
  List<double> ziele,
  List<double> referenzen,
  double schwelle,
) {
  ({double delta, double referenz})? bester;

  for (final ziel in ziele) {
    for (final referenz in referenzen) {
      final delta = referenz - ziel;

      if (delta.abs() > schwelle) continue;

      if (bester == null || delta.abs() < bester.delta.abs()) {
        bester = (delta: delta, referenz: referenz);
      }
    }
  }

  return bester;
}
