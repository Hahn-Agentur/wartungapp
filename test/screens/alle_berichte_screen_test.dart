import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/models/bericht.dart';
import 'package:wartungs_app/screens/alle_berichte_screen.dart';

void main() {
  Bericht bericht({
    String kunde = 'Muster GmbH',
    String bereich = 'Halle 1',
    String nummer = 'K-1',
  }) {
    return Bericht(
      kundeName: kunde,
      bereichName: bereich,
      kundeNummer: nummer,
      erstelltAm: DateTime(2026, 1, 1),
    );
  }

  test('leere Suche liefert alle Berichte', () {
    final liste = [bericht(), bericht(kunde: 'Andere')];

    expect(filtereBerichte(liste, ''), hasLength(2));
    expect(filtereBerichte(liste, '   '), hasLength(2));
  });

  test('filtert nach Kunde, Bereich und Nummer (ohne Groß/Klein)', () {
    final liste = [
      bericht(kunde: 'Muster GmbH', bereich: 'Produktion', nummer: 'K-1001'),
      bericht(kunde: 'Beispiel AG', bereich: 'Lager', nummer: 'K-2002'),
    ];

    expect(filtereBerichte(liste, 'beispiel'), hasLength(1));
    expect(filtereBerichte(liste, 'PRODUKTION'), hasLength(1));
    expect(filtereBerichte(liste, 'k-2002'), hasLength(1));
    expect(filtereBerichte(liste, 'gibtsnicht'), isEmpty);
  });
}
