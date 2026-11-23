import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wartungs_app/services/komponenten_foto_service.dart';

void main() {
  late Directory dokumente;
  late LokalerKomponentenFotoService service;

  setUp(() async {
    dokumente = await Directory.systemTemp.createTemp('komponenten_foto_');
    service = LokalerKomponentenFotoService(
      dokumenteVerzeichnis: () async => dokumente,
    );
  });

  tearDown(() async {
    if (await dokumente.exists()) {
      await dokumente.delete(recursive: true);
    }
  });

  test('kopiert ein Bild in den App-Speicher und entfernt es wieder', () async {
    final quelle = File(p.join(dokumente.path, 'quelle.jpg'));
    await quelle.writeAsBytes([1, 2, 3, 4]);

    final ziel = await service.speichere('komponente-1', quelle.path);

    expect(
      p.isWithin(p.join(dokumente.path, 'komponentenfotos'), ziel),
      isTrue,
    );
    expect(await File(ziel).exists(), isTrue);
    expect(service.mimeTypFuer(ziel), 'image/jpeg');

    await service.entferne(ziel);

    expect(await File(ziel).exists(), isFalse);
  });

  test('lehnt fehlende und nicht unterstützte Dateien ab', () async {
    await expectLater(
      service.speichere('komponente-1', p.join(dokumente.path, 'fehlt.jpg')),
      throwsA(isA<KomponentenFotoException>()),
    );

    final text = File(p.join(dokumente.path, 'notiz.txt'));
    await text.writeAsString('kein Bild');

    await expectLater(
      service.speichere('komponente-1', text.path),
      throwsA(isA<KomponentenFotoException>()),
    );
  });
}
