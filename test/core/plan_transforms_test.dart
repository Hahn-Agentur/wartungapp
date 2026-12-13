import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/core/plan/plan_transforms.dart';
import 'package:wartungs_app/core/plan/plan_werkzeuge.dart';
import 'package:wartungs_app/models/anlagenplan.dart';
import 'package:wartungs_app/models/plan_element.dart';

const _plan = Anlagenplan(
  id: 'plan-1',
  bereichId: 'bereich-1',
  name: 'Testplan',
  breite: 420,
  hoehe: 297,
);

PlanElement _element({
  required String lokalId,
  String? anlagenId,
  double x = 0,
  double y = 0,
  double breite = 40,
  double hoehe = 20,
  double rotation = 0,
}) {
  return PlanElement(
    lokalId: lokalId,
    planId: 'plan-1',
    anlagenId: anlagenId,
    x: x,
    y: y,
    breite: breite,
    hoehe: hoehe,
    rotation: rotation,
  );
}

void main() {
  test('dreht Elemente und normalisiert auf 0 bis 360 Grad', () {
    expect(drehen(_element(lokalId: 'a', rotation: 350), 20).rotation, 10);
    expect(drehen(_element(lokalId: 'a', rotation: 10), -30).rotation, 340);
    expect(drehen(_element(lokalId: 'a', rotation: 0), 90).rotation, 90);
  });

  test('skaliert um den Mittelpunkt und begrenzt die Größe', () {
    final original = _element(
      lokalId: 'a',
      x: 100,
      y: 100,
      breite: 80,
      hoehe: 40,
    );

    final skaliert = skalieren(original, 2, _plan);

    expect(skaliert.breite, 160);
    expect(skaliert.hoehe, 80);
    expect(skaliert.x + skaliert.breite / 2, closeTo(140, 0.001));
    expect(skaliert.y + skaliert.hoehe / 2, closeTo(120, 0.001));

    final winzig = skalieren(original, 0.0001, _plan);
    expect(winzig.breite, 10);
    expect(winzig.hoehe, 10);
  });

  test('Kopien verlieren die Anlagenverknüpfung und werden versetzt', () {
    final original = _element(
      lokalId: 'a',
      anlagenId: 'anlage-1',
      x: 100,
      y: 100,
      breite: 80,
      hoehe: 40,
    );

    final kopie = kopieren(original, neueLokalId: 'b', plan: _plan);

    expect(kopie.lokalId, 'b');
    expect(kopie.anlagenId, isNull);
    expect(kopie.x, 112);
    expect(kopie.y, 112);
  });

  test('Ausrichtung rastet an Mittelpunkten anderer Elemente ein', () {
    final dragged = _element(lokalId: 'drag', x: 118, y: 110);
    final other = _element(
      lokalId: 'other',
      x: 100,
      y: 100,
      breite: 80,
      hoehe: 40,
    );

    final ergebnis = mitAusrichtung(
      element: dragged,
      neuesX: 118,
      neuesY: 110,
      andere: [dragged, other],
      plan: _plan,
    );

    expect(ergebnis.x, closeTo(120, 0.001));
    expect(ergebnis.hilfslinienX, contains(140));
    expect(ergebnis.y, closeTo(110, 0.001));
    expect(ergebnis.hilfslinienY, contains(120));
  });

  test('Ausrichtung rastet an der Planmitte ein', () {
    final dragged = _element(lokalId: 'drag', x: 190, y: 138);

    final ergebnis = mitAusrichtung(
      element: dragged,
      neuesX: 189,
      neuesY: 138,
      andere: [dragged],
      plan: _plan,
    );

    expect(ergebnis.x, closeTo(190, 0.001));
    expect(ergebnis.hilfslinienX, contains(210));
    expect(ergebnis.y, closeTo(138.5, 0.001));
    expect(ergebnis.hilfslinienY, contains(148.5));
  });

  test('ändert Breite und Höhe unabhängig und behält die Position', () {
    final original = _element(
      lokalId: 'gurt',
      x: 100,
      y: 50,
      breite: 120,
      hoehe: 30,
    );

    final geaendert = groesseAendern(
      original,
      breite: 300,
      hoehe: 30,
      plan: _plan,
    );

    expect(geaendert.breite, 300);
    expect(geaendert.hoehe, 30);
    expect(geaendert.x, 100);
    expect(geaendert.y, 50);
  });

  test('begrenzt die Größe auf die Planfläche', () {
    final original = _element(
      lokalId: 'a',
      x: 400,
      y: 280,
      breite: 40,
      hoehe: 20,
    );

    final geaendert = groesseAendern(
      original,
      breite: 500,
      hoehe: 500,
      plan: _plan,
    );

    expect(geaendert.breite, 420);
    expect(geaendert.hoehe, 297);
    expect(geaendert.x, 0);
    expect(geaendert.y, 0);
  });

  test(
    'Pfeil-Element wird erkannt und behält die Beschriftung beim Kopieren',
    () {
      final pfeil = PlanElement(
        lokalId: 'pfeil',
        planId: 'plan-1',
        geometrie: planPfeilGeometrie,
        eigenschaften: const {'art': planPfeilArt},
        bezeichnung: 'Produktionslaufrichtung',
        x: 10,
        y: 10,
        breite: 240,
        hoehe: 40,
      );

      expect(pfeil.istPfeil, isTrue);
      expect(_element(lokalId: 'normal').istPfeil, isFalse);
      expect(pfeil.istUmgekehrt, isFalse);

      final pfeilUmgekehrt = pfeil.copyWith(
        eigenschaften: {...pfeil.eigenschaften, 'umgekehrt': true},
      );
      expect(pfeilUmgekehrt.istUmgekehrt, isTrue);

      final kopie = kopieren(pfeil, neueLokalId: 'pfeil-2', plan: _plan);

      expect(kopie.istPfeil, isTrue);
      expect(kopie.bezeichnung, 'Produktionslaufrichtung');
    },
  );

  test('rotierteGroesse vertauscht Breite und Höhe bei 90°', () {
    final element = _element(
      lokalId: 'a',
      breite: 120,
      hoehe: 30,
      rotation: 90,
    );

    final box = rotierteGroesse(element);

    expect(box.breite, closeTo(30, 0.001));
    expect(box.hoehe, closeTo(120, 0.001));
  });

  test('verschiebt ein 90° gedrehtes Element bis zum Rand', () {
    final element = _element(
      lokalId: 'a',
      x: 100,
      y: 100,
      breite: 120,
      hoehe: 30,
      rotation: 90,
    );

    final box = rotierteGroesse(element);
    final linksVersatz = element.breite / 2 - box.breite / 2;
    final rechtsVersatz = element.breite / 2 + box.breite / 2;

    // Nach links schieben → sichtbare linke Kante = 0.
    final links = begrenzeAufPlan(element, -500, 100, _plan);
    expect(links.x + linksVersatz, closeTo(0, 0.001));

    // Nach rechts schieben → sichtbare rechte Kante = Planbreite.
    final rechts = begrenzeAufPlan(element, 5000, 100, _plan);
    expect(rechts.x + rechtsVersatz, closeTo(_plan.breite, 0.001));
  });

  test('mit Ausrichtung bleibt ein 90°-Element am linken Rand', () {
    final element = _element(
      lokalId: 'a',
      x: 100,
      y: 100,
      breite: 120,
      hoehe: 30,
      rotation: 90,
    );

    final ergebnis = mitAusrichtung(
      element: element,
      neuesX: -500,
      neuesY: 100,
      andere: [element],
      plan: _plan,
    );

    final box = rotierteGroesse(element);
    final sichtbareLinks = ergebnis.x + element.breite / 2 - box.breite / 2;

    expect(sichtbareLinks, closeTo(0, 0.001));
  });
}
