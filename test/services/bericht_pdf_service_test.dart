import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/models/bericht.dart';
import 'package:wartungs_app/models/firmendaten.dart';
import 'package:wartungs_app/services/bericht_pdf_service.dart';

void main() {
  test('erzeugt ein gültiges PDF mit Kopf, Anlagen und Komponenten', () async {
    final bericht = Bericht(
      kundeName: 'Muster GmbH',
      bereichName: 'Produktion',
      erstelltAm: DateTime(2026, 1, 1),
      anlagen: const [
        BerichtAnlage(
          id: 'a1',
          name: 'Presse',
          nummer: 'A-1',
          typ: 'Presse',
          status: 'inOrdnung',
          komponenten: [
            BerichtKomponente(
              id: 'k1',
              name: 'Pumpe',
              nummer: 'K-01',
              stueckzahl: 1,
              beschreibung: 'Hauptpumpe',
              status: 'inOrdnung',
              letzteBemerkung: 'Alles gut',
              fotos: [
                BerichtFoto(
                  beschreibung: 'Defekt',
                  pfad: '/nicht/vorhanden.png',
                  mimeTyp: 'image/png',
                ),
              ],
            ),
          ],
        ),
      ],
    );

    final bytes = await const BerichtPdfService().erstelle(bericht);

    expect(bytes.length, greaterThan(1000));
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });

  test('erzeugt ein PDF mit Firmendaten und Logo', () async {
    final logo = File('${Directory.systemTemp.path}/firmenlogo-test.png');
    await logo.writeAsBytes(
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8'
        'z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
      ),
    );

    try {
      final bericht = Bericht(
        kundeName: 'Muster GmbH',
        bereichName: 'Produktion',
        kundeNummer: 'K-1001',
        erstelltAm: DateTime(2026, 1, 1),
        firma: Firmendaten(
          name: 'Zschörnig GmbH',
          adresse: 'Benzstr. 7',
          telefon: '07245 1',
          email: 'info@zsch.de',
          webseite: 'zsch.de',
          logoPfad: logo.path,
        ),
      );

      final bytes = await const BerichtPdfService().erstelle(bericht);

      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    } finally {
      if (await logo.exists()) await logo.delete();
    }
  });
}
