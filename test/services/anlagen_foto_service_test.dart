import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wartungs_app/core/database/app_database.dart';
import 'package:wartungs_app/services/anlagen_foto_service.dart';

void main() {
  late AppDatabase datenbank;
  late Directory dokumente;
  late LokalerAnlagenFotoService service;

  setUp(() async {
    datenbank = AppDatabase.forTesting(NativeDatabase.memory());
    dokumente = await Directory.systemTemp.createTemp('wartungs_foto_test_');
    service = LokalerAnlagenFotoService(
      datenbank,
      dokumenteVerzeichnis: () async => dokumente,
    );
  });

  tearDown(() async {
    await datenbank.close();

    if (await dokumente.exists()) {
      await dokumente.delete(recursive: true);
    }
  });

  Future<File> quelleErzeugen(String name) async {
    final datei = File(p.join(dokumente.path, name));
    await datei.writeAsBytes([1, 2, 3, 4]);
    return datei;
  }

  test('kopiert ein Bild in den App-Speicher und speichert den Pfad', () async {
    final quelle = await quelleErzeugen('quelle.jpg');

    final ziel = await service.speichere('anlage-1', quelle.path);

    expect(p.isWithin(p.join(dokumente.path, 'anlagenfotos'), ziel), isTrue);
    expect(await File(ziel).exists(), isTrue);
    expect(await datenbank.anlagenFotoPfad('anlage-1'), ziel);
  });

  test('ersetzt ein vorhandenes Foto und löscht die alte Datei', () async {
    final erste = await quelleErzeugen('erste.jpg');
    final zweite = await quelleErzeugen('zweite.jpg');

    final ersterPfad = await service.speichere('anlage-1', erste.path);
    final zweiterPfad = await service.speichere('anlage-1', zweite.path);

    expect(zweiterPfad, isNot(ersterPfad));
    expect(await File(ersterPfad).exists(), isFalse);
    expect(await File(zweiterPfad).exists(), isTrue);
    expect(await datenbank.anlagenFotoPfad('anlage-1'), zweiterPfad);
  });

  test('entfernt Metadaten und Datei', () async {
    final quelle = await quelleErzeugen('foto.png');

    final ziel = await service.speichere('anlage-1', quelle.path);
    await service.entferne('anlage-1', ziel);

    expect(await datenbank.anlagenFotoPfad('anlage-1'), isNull);
    expect(await File(ziel).exists(), isFalse);
  });

  test('lehnt fehlende und nicht unterstützte Dateien ab', () async {
    await expectLater(
      service.speichere('anlage-1', p.join(dokumente.path, 'fehlt.jpg')),
      throwsA(isA<AnlagenFotoException>()),
    );

    final text = File(p.join(dokumente.path, 'notiz.txt'));
    await text.writeAsString('kein bild');

    await expectLater(
      service.speichere('anlage-1', text.path),
      throwsA(isA<AnlagenFotoException>()),
    );
  });
}
