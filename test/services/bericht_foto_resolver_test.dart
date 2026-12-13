import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/core/database/app_database.dart';
import 'package:wartungs_app/models/bericht.dart';
import 'package:wartungs_app/services/bericht_foto_resolver.dart';
import 'package:wartungs_app/services/komponenten_foto_service.dart';

import '../helpers/fake_api_client.dart';

class _TempFotoService implements KomponentenFotoService {
  _TempFotoService(this.verzeichnis);

  final Directory verzeichnis;
  var _zaehler = 0;

  @override
  Future<String> speichereBytes(
    String komponenteId,
    List<int> bytes,
    String endung,
  ) async {
    final datei = File(
      '${verzeichnis.path}/$komponenteId-${_zaehler++}$endung',
    );
    await datei.writeAsBytes(bytes);
    return datei.path;
  }

  @override
  Future<String> speichere(String komponenteId, String quellPfad) async =>
      quellPfad;

  @override
  Future<void> entferne(String? pfad) async {}

  @override
  String mimeTypFuer(String pfad) => 'image/jpeg';
}

void main() {
  late AppDatabase datenbank;

  setUp(() {
    datenbank = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await datenbank.close();
  });

  test('BerichtFoto speichert die stabilen Foto-IDs', () {
    const foto = BerichtFoto(
      beschreibung: 'Defekt',
      pfad: '/alt/pfad.jpg',
      mimeTyp: 'image/jpeg',
      serverFotoId: 'server-1',
      clientFotoId: 'client-1',
    );

    final wieder = BerichtFoto.ausJson(foto.toJson());

    expect(wieder.serverFotoId, 'server-1');
    expect(wieder.clientFotoId, 'client-1');
    expect(wieder.pfad, '/alt/pfad.jpg');
  });

  test(
    'findet die lokale Datei über die Server-ID (veralteter Pfad)',
    () async {
      final verzeichnis = await Directory.systemTemp.createTemp('berichtfoto');
      addTearDown(() => verzeichnis.delete(recursive: true));

      final datei = File('${verzeichnis.path}/aktuell.jpg')
        ..writeAsBytesSync(const [1, 2, 3]);

      await datenbank.komponentenFotoSpeichern(
        KomponentenFotosCompanion.insert(
          komponenteId: 'k-1',
          serverFotoId: const Value('server-1'),
          pfad: datei.path,
          beschreibung: 'Defekt',
          mimeTyp: 'image/jpeg',
          aufgenommenAm: DateTime(2026, 1, 1),
        ),
      );

      final resolver = BerichtFotoResolver(
        datenbank,
        FakeApiClient(),
        _TempFotoService(verzeichnis),
      );

      final ergebnis = await resolver.loese(
        const BerichtFoto(
          beschreibung: 'Defekt',
          pfad: '/nicht/mehr/vorhanden.jpg',
          mimeTyp: 'image/jpeg',
          serverFotoId: 'server-1',
        ),
      );

      expect(ergebnis?.path, datei.path);
    },
  );

  test('lädt fehlende Fotos vom Server und legt sie ab', () async {
    final verzeichnis = await Directory.systemTemp.createTemp('berichtfoto');
    addTearDown(() => verzeichnis.delete(recursive: true));

    final resolver = BerichtFotoResolver(
      datenbank,
      FakeApiClient(),
      _TempFotoService(verzeichnis),
    );

    final ergebnis = await resolver.loese(
      const BerichtFoto(
        beschreibung: 'Defekt',
        pfad: '/fehlt.jpg',
        mimeTyp: 'image/jpeg',
        serverFotoId: 'server-1',
      ),
      komponenteId: 'k-1',
    );

    expect(ergebnis, isNotNull);
    expect(ergebnis!.existsSync(), isTrue);
  });

  test('gibt null ohne lokale Datei und ohne Server-ID', () async {
    final verzeichnis = await Directory.systemTemp.createTemp('berichtfoto');
    addTearDown(() => verzeichnis.delete(recursive: true));

    final resolver = BerichtFotoResolver(
      datenbank,
      FakeApiClient(),
      _TempFotoService(verzeichnis),
    );

    final ergebnis = await resolver.loese(
      const BerichtFoto(
        beschreibung: 'Defekt',
        pfad: '/fehlt.jpg',
        mimeTyp: 'image/jpeg',
      ),
    );

    expect(ergebnis, isNull);
  });
}
