import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/core/database/app_database.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase datenbank;

  setUp(() {
    datenbank = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await datenbank.close();
  });

  test('speichert und liest lokale Metadaten', () async {
    await datenbank
        .into(datenbank.localMeta)
        .insert(LocalMetaCompanion.insert(key: 'test', value: 'wert'));

    final eintrag = await (datenbank.select(
      datenbank.localMeta,
    )..where((t) => t.key.equals('test'))).getSingle();

    expect(eintrag.value, 'wert');
  });

  test('erzeugt eine stabile Geräte-ID', () async {
    final ersteId = await datenbank.geraeteId();
    final zweiteId = await datenbank.geraeteId();

    expect(ersteId, isNotEmpty);
    expect(zweiteId, ersteId);
  });

  test('speichert und löscht Anlagenfoto-Pfade', () async {
    await datenbank.anlagenFotoSpeichern('anlage-1', '/a.jpg');
    await datenbank.anlagenFotoSpeichern('anlage-2', '/b.jpg');

    expect(await datenbank.anlagenFotosLaden(), {
      'anlage-1': '/a.jpg',
      'anlage-2': '/b.jpg',
    });
    expect(await datenbank.anlagenFotoPfad('anlage-1'), '/a.jpg');

    await datenbank.anlagenFotoLoeschen('anlage-1');

    expect(await datenbank.anlagenFotoPfad('anlage-1'), isNull);
    expect(await datenbank.anlagenFotosLaden(), {'anlage-2': '/b.jpg'});
  });

  test('speichert und löscht Berichte', () async {
    await datenbank.berichtSpeichern(
      BerichteCompanion.insert(
        kundeName: 'Muster GmbH',
        bereichName: 'Produktion',
        zeitraumVon: Value(DateTime(2026, 1, 1)),
        zeitraumBis: Value(DateTime(2026, 12, 31)),
        erstelltAm: DateTime(2026, 12, 31),
        daten: '{"anlagen":[]}',
      ),
    );

    final geladen = await datenbank.berichteLaden();

    expect(geladen, hasLength(1));
    expect(geladen.first.kundeName, 'Muster GmbH');
    expect(geladen.first.bereichName, 'Produktion');

    await datenbank.berichtLoeschen(geladen.first.id);

    expect(await datenbank.berichteLaden(), isEmpty);
  });

  test('speichert, ändert und löscht Komponentenfotos', () async {
    final id = await datenbank.komponentenFotoSpeichern(
      KomponentenFotosCompanion.insert(
        komponenteId: 'komponente-1',
        pfad: '/a.jpg',
        beschreibung: 'Defekt',
        mimeTyp: 'image/jpeg',
        aufgenommenAm: DateTime(2026, 1, 1),
        clientFotoId: const Value('client-1'),
      ),
    );

    var fotos = await datenbank.komponentenFotosLaden();

    expect(fotos, hasLength(1));
    expect(fotos.single.beschreibung, 'Defekt');
    expect(fotos.single.clientFotoId, 'client-1');

    await datenbank.komponentenFotoAktualisieren(
      id,
      beschreibung: 'Defekt Antrieb',
    );
    await datenbank.komponentenFotoServerIdSetzen(id, 'server-1');

    fotos = await datenbank.komponentenFotosLaden();
    expect(fotos.single.beschreibung, 'Defekt Antrieb');
    expect(fotos.single.serverFotoId, 'server-1');

    await datenbank.komponentenFotoLoeschen(id);

    expect(await datenbank.komponentenFotosLaden(), isEmpty);
  });

  test('setzt Foto-Pfad und markiert Fotos als gelöscht', () async {
    final id = await datenbank.komponentenFotoSpeichern(
      KomponentenFotosCompanion.insert(
        komponenteId: 'komponente-1',
        pfad: '/a.jpg',
        beschreibung: 'Defekt',
        mimeTyp: 'image/jpeg',
        aufgenommenAm: DateTime(2026, 1, 1),
      ),
    );

    var fotos = await datenbank.komponentenFotosLaden();
    expect(fotos.single.geloescht, isFalse);

    await datenbank.komponentenFotoPfadSetzen(id, '/b.jpg');
    fotos = await datenbank.komponentenFotosLaden();
    expect(fotos.single.pfad, '/b.jpg');

    await datenbank.komponentenFotoAlsGeloeschtMarkieren(id);
    fotos = await datenbank.komponentenFotosLaden();
    expect(fotos.single.geloescht, isTrue);
  });
}
