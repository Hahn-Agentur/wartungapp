import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/models/bericht.dart';
import 'package:wartungs_app/models/firmendaten.dart';

void main() {
  test('Bericht speichert und liest Firmendaten', () {
    const firma = Firmendaten(
      name: 'Muster GmbH',
      adresse: 'Musterweg 1',
      telefon: '0721 1',
      email: 'info@muster.de',
      webseite: 'muster.de',
    );

    final bericht = Bericht(
      kundeName: 'Kunde',
      bereichName: 'Bereich',
      kundeNummer: 'K-1001',
      erstelltAm: DateTime(2026, 1, 1),
      firma: firma,
    );

    final json = bericht.toJson();
    expect(json['firma'], isA<Map>());

    final wieder = Bericht.ausJson(
      kundeName: 'Kunde',
      bereichName: 'Bereich',
      erstelltAm: DateTime(2026, 1, 1),
      daten: json,
    );

    expect(wieder.kundeNummer, 'K-1001');
    expect(wieder.firma?.name, 'Muster GmbH');
    expect(wieder.firma?.email, 'info@muster.de');
  });
}
