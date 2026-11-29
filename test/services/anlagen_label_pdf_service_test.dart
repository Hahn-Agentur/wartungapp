import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/models/firmendaten.dart';
import 'package:wartungs_app/services/anlagen_label_pdf_service.dart';

void main() {
  test('erzeugt ein PDF-Etikett (50 × 80 mm) mit QR-Code', () async {
    const firma = Firmendaten(
      name: 'Muster GmbH',
      adresse: 'Musterweg 1',
      telefon: '0721 1',
      email: 'info@muster.de',
    );

    final bytes = await const AnlagenLabelPdfService().erstelle(
      firma: firma,
      anlagenNummer: '433',
      anlagenName: 'Eckumsetzer',
      qrLink: 'https://wartung.example.com/anlage/anlage-1',
      optionen: const AnlagenLabelOptionen(
        adresse: true,
        telefon: true,
        email: true,
        zusatztext: 'Nur im Notfall öffnen',
      ),
    );

    expect(bytes.length, greaterThan(500));
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}
