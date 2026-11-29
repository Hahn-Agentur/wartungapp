import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/models/firmendaten.dart';
import 'package:wartungs_app/services/anlagen_label_pdf_service.dart';

Future<Uint8List> _png() async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    const ui.Rect.fromLTWH(0, 0, 16, 16),
    ui.Paint()..color = const ui.Color(0xFF3366CC),
  );
  final image = await recorder.endRecording().toImage(16, 16);
  final daten = await image.toByteData(format: ui.ImageByteFormat.png);
  return daten!.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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

  test('Etikett mit Logo und allen Feldern läuft nicht über', () async {
    final datei = File(
      '${Directory.systemTemp.path}/wartungs_app_logo_test.png',
    );
    await datei.writeAsBytes(await _png());
    addTearDown(() async {
      if (await datei.exists()) await datei.delete();
    });

    final firma = Firmendaten(
      name: 'Muster GmbH',
      adresse: 'Musterweg 1',
      telefon: '0721 1',
      email: 'info@muster.de',
      logoPfad: datei.path,
    );

    final bytes = await const AnlagenLabelPdfService().erstelle(
      firma: firma,
      anlagenNummer: '433',
      anlagenName: 'Eckumsetzer',
      qrLink: 'https://wartung.example.com/anlage/anlage-1',
      optionen: const AnlagenLabelOptionen(
        logo: true,
        adresse: true,
        telefon: true,
        email: true,
        zusatztext: 'Zusatztext',
      ),
    );

    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}
