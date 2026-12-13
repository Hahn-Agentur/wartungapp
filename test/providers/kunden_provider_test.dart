import 'dart:async';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/core/database/app_database.dart';
import 'package:wartungs_app/core/database/database_provider.dart';
import 'package:wartungs_app/core/stammdaten_lookup.dart';
import 'package:wartungs_app/models/anlage.dart';
import 'package:wartungs_app/models/anlagen_komponente.dart';
import 'package:wartungs_app/models/bereich.dart';
import 'package:wartungs_app/models/komponenten_status.dart';
import 'package:wartungs_app/models/kunde.dart';
import 'package:wartungs_app/providers/anlagen_foto_provider.dart';
import 'package:wartungs_app/providers/auth_provider.dart';
import 'package:wartungs_app/providers/komponenten_foto_provider.dart';
import 'package:wartungs_app/providers/kunden_provider.dart';
import 'package:wartungs_app/services/api_client.dart';

import '../helpers/fake_anlagen_foto_service.dart';
import '../helpers/fake_api_client.dart';
import '../helpers/fake_komponenten_foto_service.dart';

class _VerzoegerterApiClient extends FakeApiClient {
  _VerzoegerterApiClient(this.fertig);

  final Completer<void> fertig;
  var _aufrufe = 0;

  @override
  Future<Map<String, dynamic>> syncChanges({
    required int since,
    int limit = 200,
  }) async {
    _aufrufe++;
    if (_aufrufe > 1) await fertig.future;
    return super.syncChanges(since: since, limit: limit);
  }

  @override
  Future<Map<String, dynamic>> snapshot() async {
    _aufrufe++;
    if (_aufrufe > 1) await fertig.future;
    return super.snapshot();
  }
}

class _FehlschlagenderSnapshotApiClient extends FakeApiClient {
  var _aufrufe = 0;

  @override
  Future<Map<String, dynamic>> syncChanges({
    required int since,
    int limit = 200,
  }) async {
    throw const ApiException(500, 'Serverfehler');
  }

  @override
  Future<Map<String, dynamic>> snapshot() async {
    _aufrufe++;
    if (_aufrufe > 1) {
      throw const ApiException(500, 'Serverfehler');
    }
    return super.snapshot();
  }
}

class _VerzoegerterFotoApiClient extends FakeApiClient {
  _VerzoegerterFotoApiClient(this.fertig, {super.snapshot});

  final Completer<void> fertig;

  @override
  Future<Uint8List> getBytes(String pfad) async {
    await fertig.future;
    return super.getBytes(pfad);
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late ProviderContainer container;
  late FakeAnlagenFotoService fotoService;
  late AppDatabase datenbank;

  setUp(() {
    fotoService = FakeAnlagenFotoService();
    datenbank = AppDatabase.forTesting(NativeDatabase.memory());
    container = ProviderContainer.test(
      overrides: [
        apiClientProvider.overrideWithValue(FakeApiClient()),
        aktuellerBenutzerProvider.overrideWithValue(testBenutzer),
        anlagenFotoServiceProvider.overrideWithValue(fotoService),
        appDatabaseProvider.overrideWithValue(datenbank),
        komponentenFotoServiceProvider.overrideWithValue(
          FakeKomponentenFotoService(),
        ),
      ],
    );
  });

  tearDown(() async {
    await datenbank.close();
  });

  KundenNotifier notifier() => container.read(kundenProvider.notifier);

  Future<List<Kunde>> kunden() => container.read(kundenProvider.future);

  ProviderContainer containerMit(ApiClient api) {
    return ProviderContainer.test(
      overrides: [
        apiClientProvider.overrideWithValue(api),
        aktuellerBenutzerProvider.overrideWithValue(testBenutzer),
        anlagenFotoServiceProvider.overrideWithValue(FakeAnlagenFotoService()),
        appDatabaseProvider.overrideWithValue(datenbank),
        komponentenFotoServiceProvider.overrideWithValue(
          FakeKomponentenFotoService(),
        ),
      ],
    );
  }

  Map<String, dynamic> snapshotMitServerFoto({
    String id = 'foto-srv-1',
    String clientFotoId = 'client-x',
    String beschreibung = 'Von Gerät B',
  }) {
    final snapshot = seedSnapshot();
    snapshot['fotos'] = [
      {
        'id': id,
        'komponenteId': 'komponente-1',
        'clientFotoId': clientFotoId,
        'mimeTyp': 'image/jpeg',
        'beschreibung': beschreibung,
        'aufgenommenAm': '2026-02-01T08:00:00.000Z',
        'dateiUrl': '/api/fotos/$id/datei',
      },
    ];

    return snapshot;
  }

  Future<String> neuenKundenAnlegen() async {
    final vorher = await kunden();

    await notifier().kundeHinzufuegen(
      const Kunde(
        name: 'Test GmbH',
        nummer: 'K-9999',
        adresse: 'Teststraße 1',
        ansprechpartner: 'Erika Test',
        telefon: '0123',
        email: 'test@example.com',
      ),
    );

    final nachher = await kunden();
    expect(nachher, hasLength(vorher.length + 1));

    return nachher.last.id!;
  }

  Future<({String bereichId, String anlageId})> bereichUndAnlageAnlegen(
    String kundenId,
  ) async {
    await notifier().bereichHinzufuegen(
      kundenId,
      const Bereich(name: 'Produktion', beschreibung: 'Halle 1'),
    );

    final kunde = findeKunde(await kunden(), kundenId)!;
    final bereichId = kunde.bereiche.last.id!;

    await notifier().anlageHinzufuegen(
      bereichId,
      const Anlage(
        name: 'Presse',
        nummer: 'A-1',
        typ: 'Hydraulik',
        beschreibung: '',
      ),
    );

    final bereich = findeBereich(await kunden(), bereichId)!.bereich;
    final anlageId = bereich.anlagen.last.id!;

    return (bereichId: bereichId, anlageId: anlageId);
  }

  Anlage anlageMitId(List<Kunde> kunden, String id) =>
      findeAnlage(kunden, id)!.anlage;

  test('lädt die Stammdaten vom Backend', () async {
    final geladen = await kunden();

    expect(geladen, hasLength(2));
    expect(geladen[0].bereiche, hasLength(1));
    expect(geladen[0].bereiche[0].anlagen, hasLength(1));
    expect(geladen[0].bereiche[0].anlagen[0].komponenten, hasLength(1));
  });

  test('behält Daten während der Aktualisierung', () async {
    final fertig = Completer<void>();
    final eigenerContainer = ProviderContainer.test(
      overrides: [
        apiClientProvider.overrideWithValue(_VerzoegerterApiClient(fertig)),
        aktuellerBenutzerProvider.overrideWithValue(testBenutzer),
        anlagenFotoServiceProvider.overrideWithValue(FakeAnlagenFotoService()),
        appDatabaseProvider.overrideWithValue(
          AppDatabase.forTesting(NativeDatabase.memory()),
        ),
        komponentenFotoServiceProvider.overrideWithValue(
          FakeKomponentenFotoService(),
        ),
      ],
    );

    await eigenerContainer.read(kundenProvider.future);

    final aktualisieren = eigenerContainer
        .read(kundenProvider.notifier)
        .aktualisieren();

    expect(eigenerContainer.read(kundenProvider).hasValue, isTrue);
    expect(eigenerContainer.read(kundenProvider).value, hasLength(2));

    fertig.complete();

    expect(await aktualisieren, isNull);
    expect(eigenerContainer.read(kundenProvider).hasValue, isTrue);
    expect(eigenerContainer.read(kundenProvider).value, hasLength(2));
  });

  test('behält Daten bei fehlgeschlagener Aktualisierung', () async {
    final eigenerContainer = ProviderContainer.test(
      overrides: [
        apiClientProvider.overrideWithValue(
          _FehlschlagenderSnapshotApiClient(),
        ),
        aktuellerBenutzerProvider.overrideWithValue(testBenutzer),
        anlagenFotoServiceProvider.overrideWithValue(FakeAnlagenFotoService()),
        appDatabaseProvider.overrideWithValue(
          AppDatabase.forTesting(NativeDatabase.memory()),
        ),
        komponentenFotoServiceProvider.overrideWithValue(
          FakeKomponentenFotoService(),
        ),
      ],
    );

    await eigenerContainer.read(kundenProvider.future);

    final fehler = await eigenerContainer
        .read(kundenProvider.notifier)
        .aktualisieren();

    expect(fehler, isA<ApiException>());

    final zustand = eigenerContainer.read(kundenProvider);
    expect(zustand.isLoading, isFalse);
    expect(zustand.hasValue, isTrue);
    expect(zustand.value, hasLength(2));
  });

  test('wendet Delta-Änderungen an und aktualisiert den Cursor', () async {
    final api = FakeApiClient();
    final eigenerContainer = containerMit(api);

    await eigenerContainer.read(kundenProvider.future);
    expect(api.snapshotAufrufe, 1);

    api.syncChangesAntwort = [
      {
        'seq': 4,
        'entity': 'kunde',
        'entityId': 'kunde-1',
        'operation': 'upsert',
        'revision': 2,
        'payload': {
          'id': 'kunde-1',
          'name': 'Muster Industrie GmbH (neu)',
          'nummer': 'K-1001',
          'adresse': '',
          'ansprechpartner': '',
          'telefon': '',
          'email': '',
          'revision': 2,
        },
      },
      {
        'seq': 5,
        'entity': 'komponente',
        'entityId': 'komponente-9',
        'operation': 'upsert',
        'revision': 1,
        'payload': {
          'id': 'komponente-9',
          'anlagenId': 'anlage-1',
          'name': 'Neue Komponente',
          'nummer': 'K-09',
          'stueckzahl': 1,
          'beschreibung': '',
          'status': 'inOrdnung',
          'revision': 1,
        },
      },
    ];

    await eigenerContainer.read(kundenProvider.notifier).aktualisieren();

    // Kein Voll-Snapshot, nur Delta seit dem gespeicherten Cursor.
    expect(api.snapshotAufrufe, 1);
    expect(api.letzterChangesCursor, 3);

    final geladen = await eigenerContainer.read(kundenProvider.future);
    final kunde = geladen.firstWhere((k) => k.id == 'kunde-1');
    expect(kunde.name, 'Muster Industrie GmbH (neu)');
    expect(
      kunde.bereiche[0].anlagen[0].komponenten.map((k) => k.id),
      contains('komponente-9'),
    );

    expect(await datenbank.syncCursorLesen(), 5);
  });

  test('lädt bei Löschungen den vollständigen Snapshot', () async {
    final api = FakeApiClient();
    final eigenerContainer = containerMit(api);

    await eigenerContainer.read(kundenProvider.future);
    expect(api.snapshotAufrufe, 1);

    api.syncChangesAntwort = [
      {
        'seq': 4,
        'entity': 'kunde',
        'entityId': 'kunde-2',
        'operation': 'delete',
        'revision': 2,
        'payload': {'id': 'kunde-2'},
      },
    ];

    await eigenerContainer.read(kundenProvider.notifier).aktualisieren();

    // Löschung einer gecachten Entität → kompletter Snapshot.
    expect(api.snapshotAufrufe, 2);
  });

  test('legt Kunde, Bereich, Anlage und Komponente an', () async {
    final kundenId = await neuenKundenAnlegen();
    final ids = await bereichUndAnlageAnlegen(kundenId);

    await notifier().komponenteHinzufuegen(
      ids.anlageId,
      const AnlagenKomponente(name: 'Motor', nummer: 'M-1', beschreibung: ''),
    );

    final anlage = anlageMitId(await kunden(), ids.anlageId);
    expect(anlage.id, isNotNull);
    expect(anlage.komponenten, hasLength(1));
    expect(anlage.komponenten[0].stueckzahl, 1);
  });

  test('Komponentenstatus bestimmt den Anlagenstatus', () async {
    final kundenId = await neuenKundenAnlegen();
    final ids = await bereichUndAnlageAnlegen(kundenId);

    await notifier().komponenteHinzufuegen(
      ids.anlageId,
      const AnlagenKomponente(name: 'Motor', nummer: 'M-1', beschreibung: ''),
    );

    expect(
      anlageMitId(await kunden(), ids.anlageId).gesamtStatus,
      KomponentenStatus.inOrdnung,
    );

    final komponenteId = anlageMitId(
      await kunden(),
      ids.anlageId,
    ).komponenten.single.id!;

    await notifier().komponenteStatusAendern(
      komponenteId,
      KomponentenStatus.nichtInOrdnung,
      'Defekt festgestellt',
    );

    expect(
      anlageMitId(await kunden(), ids.anlageId).gesamtStatus,
      KomponentenStatus.nichtInOrdnung,
    );
  });

  test('Anlage ohne Komponenten hat keinen positiven Status', () async {
    final kundenId = await neuenKundenAnlegen();
    final ids = await bereichUndAnlageAnlegen(kundenId);

    final anlage = anlageMitId(await kunden(), ids.anlageId);

    expect(anlage.hatKomponenten, isFalse);
    expect(anlage.gesamtStatusOderNull, isNull);
  });

  test('übernimmt und entfernt das Anlagenfoto dauerhaft', () async {
    final kundenId = await neuenKundenAnlegen();
    final ids = await bereichUndAnlageAnlegen(kundenId);

    await notifier().anlageFotoUebernehmen(ids.anlageId, '/tmp/foto.jpg');

    final gespeicherterPfad = anlageMitId(
      await kunden(),
      ids.anlageId,
    ).fotoPfad;

    expect(gespeicherterPfad, isNotNull);
    expect(fotoService.pfade[ids.anlageId], gespeicherterPfad);

    await notifier().anlageFotoEntfernen(ids.anlageId);

    expect(anlageMitId(await kunden(), ids.anlageId).fotoPfad, isNull);
    expect(fotoService.pfade, isEmpty);
  });

  test('lädt lokal gespeicherte Anlagenfotos beim Start', () async {
    fotoService.pfade['anlage-1'] = '/dokumente/anlagenfotos/anlage-1.jpg';

    final anlage = anlageMitId(await kunden(), 'anlage-1');

    expect(anlage.fotoPfad, '/dokumente/anlagenfotos/anlage-1.jpg');
  });

  test('bearbeitet einen Kunden und behält Bereiche', () async {
    final kundenId = await neuenKundenAnlegen();
    final ids = await bereichUndAnlageAnlegen(kundenId);
    final vorher = findeKunde(await kunden(), kundenId)!;

    await notifier().kundeBearbeiten(
      kundenId,
      vorher.copyWith(name: 'Neue Firma', telefon: '0999'),
    );

    final nachher = findeKunde(await kunden(), kundenId)!;

    expect(nachher.name, 'Neue Firma');
    expect(nachher.telefon, '0999');
    expect(nachher.id, kundenId);
    expect(nachher.bereiche, hasLength(1));
    expect(nachher.bereiche.single.id, ids.bereichId);
    expect(nachher.revision, greaterThan(vorher.revision));
  });

  test('bearbeitet einen Bereich und behält Anlagen', () async {
    final kundenId = await neuenKundenAnlegen();
    final ids = await bereichUndAnlageAnlegen(kundenId);
    final vorher = findeBereich(await kunden(), ids.bereichId)!.bereich;

    await notifier().bereichBearbeiten(
      ids.bereichId,
      vorher.copyWith(name: 'Neue Halle', beschreibung: 'Halle 9'),
    );

    final nachher = findeBereich(await kunden(), ids.bereichId)!.bereich;

    expect(nachher.name, 'Neue Halle');
    expect(nachher.beschreibung, 'Halle 9');
    expect(nachher.id, ids.bereichId);
    expect(nachher.kundenId, kundenId);
    expect(nachher.anlagen, hasLength(1));
    expect(nachher.anlagen.single.id, ids.anlageId);
    expect(nachher.revision, greaterThan(vorher.revision));
  });

  test('bearbeitet eine Anlage und behält Foto und Komponenten', () async {
    final kundenId = await neuenKundenAnlegen();
    final ids = await bereichUndAnlageAnlegen(kundenId);

    await notifier().komponenteHinzufuegen(
      ids.anlageId,
      const AnlagenKomponente(name: 'Motor', nummer: 'M-1', beschreibung: ''),
    );
    await notifier().anlageFotoUebernehmen(ids.anlageId, '/tmp/foto.jpg');

    final vorher = anlageMitId(await kunden(), ids.anlageId);

    await notifier().anlageBearbeiten(
      ids.anlageId,
      vorher.copyWith(name: 'Neue Presse', beschreibung: 'Halle 2'),
    );

    final nachher = anlageMitId(await kunden(), ids.anlageId);

    expect(nachher.name, 'Neue Presse');
    expect(nachher.beschreibung, 'Halle 2');
    expect(nachher.id, ids.anlageId);
    expect(nachher.bereicheId, ids.bereichId);
    expect(nachher.komponenten, hasLength(1));
    expect(nachher.fotoPfad, vorher.fotoPfad);
    expect(nachher.revision, greaterThan(vorher.revision));
  });

  test('ändert den Komponentenstatus über den Statusendpunkt', () async {
    final vorher = anlageMitId(await kunden(), 'anlage-1').komponenten.single;

    expect(vorher.status, KomponentenStatus.inOrdnung);

    await notifier().komponenteStatusAendern(
      'komponente-1',
      KomponentenStatus.nichtInOrdnung,
      'Defekt festgestellt',
    );

    final nachher = anlageMitId(await kunden(), 'anlage-1').komponenten.single;

    expect(nachher.status, KomponentenStatus.nichtInOrdnung);
    expect(nachher.revision, greaterThan(vorher.revision));
  });

  test('fügt Komponentenfotos hinzu, ändert Beschreibung und löscht', () async {
    await kunden();

    await notifier().fotoHinzufuegen(
      'komponente-1',
      '/tmp/defekt.jpg',
      'Defekt',
    );

    var komponente = anlageMitId(await kunden(), 'anlage-1').komponenten.single;

    expect(komponente.fotos, hasLength(1));
    expect(komponente.fotos.single.beschreibung, 'Defekt');
    expect(komponente.fotos.single.clientFotoId, isNotNull);
    expect(komponente.fotos.single.serverFotoId, isNotNull);

    final fotoId = komponente.fotos.single.id!;

    await notifier().fotoBeschreibungAendern(fotoId, 'Defekt Antrieb');

    komponente = anlageMitId(await kunden(), 'anlage-1').komponenten.single;
    expect(komponente.fotos.single.beschreibung, 'Defekt Antrieb');

    await notifier().fotoLoeschen(fotoId);

    komponente = anlageMitId(await kunden(), 'anlage-1').komponenten.single;
    expect(komponente.fotos, isEmpty);
  });

  test('lädt lokale Komponentenfotos beim Start', () async {
    await datenbank.komponentenFotoSpeichern(
      KomponentenFotosCompanion.insert(
        komponenteId: 'komponente-1',
        pfad: '/tmp/defekt.jpg',
        beschreibung: 'Defekt',
        mimeTyp: 'image/jpeg',
        aufgenommenAm: DateTime(2026, 1, 1),
      ),
    );

    final komponente = anlageMitId(
      await kunden(),
      'anlage-1',
    ).komponenten.single;

    expect(komponente.fotos, hasLength(1));
    expect(komponente.fotos.single.beschreibung, 'Defekt');
  });

  test('lädt Server-Fotos herunter und zeigt ihre Beschreibung', () async {
    final eigener = containerMit(
      FakeApiClient(snapshot: snapshotMitServerFoto()),
    );

    final notifierEigen = eigener.read(kundenProvider.notifier);
    await eigener.read(kundenProvider.future);
    await notifierEigen.fotoSync;

    final komponente = anlageMitId(
      await eigener.read(kundenProvider.future),
      'anlage-1',
    ).komponenten.single;

    expect(komponente.fotos, hasLength(1));
    expect(komponente.fotos.single.beschreibung, 'Von Gerät B');
    expect(komponente.fotos.single.serverFotoId, 'foto-srv-1');
    expect(komponente.fotos.single.clientFotoId, 'client-x');
    expect(komponente.fotos.single.id, isNotNull);
  });

  test('zeigt den Baum sofort, bevor die Fotos geladen sind', () async {
    final fertig = Completer<void>();
    final eigener = containerMit(
      _VerzoegerterFotoApiClient(fertig, snapshot: snapshotMitServerFoto()),
    );
    final notifierEigen = eigener.read(kundenProvider.notifier);

    // Der Baum ist da, obwohl der Foto-Download noch hängt.
    final sofort = await eigener.read(kundenProvider.future);
    expect(anlageMitId(sofort, 'anlage-1').komponenten.single.fotos, isEmpty);

    fertig.complete();
    await notifierEigen.fotoSync;

    final nachher = await eigener.read(kundenProvider.future);
    expect(
      anlageMitId(nachher, 'anlage-1').komponenten.single.fotos,
      hasLength(1),
    );
  });

  test(
    'legt dasselbe Server-Foto beim Aktualisieren nicht doppelt an',
    () async {
      final eigener = containerMit(
        FakeApiClient(snapshot: snapshotMitServerFoto()),
      );
      final notifierEigen = eigener.read(kundenProvider.notifier);

      await eigener.read(kundenProvider.future);
      await notifierEigen.fotoSync;
      await notifierEigen.aktualisieren();

      final komponente = anlageMitId(
        await eigener.read(kundenProvider.future),
        'anlage-1',
      ).komponenten.single;

      expect(komponente.fotos, hasLength(1));
    },
  );

  test('holt ausstehende Komponentenfotos beim Laden nach', () async {
    await datenbank.komponentenFotoSpeichern(
      KomponentenFotosCompanion.insert(
        komponenteId: 'komponente-1',
        pfad: '/tmp/offline.jpg',
        beschreibung: 'Offline',
        mimeTyp: 'image/jpeg',
        aufgenommenAm: DateTime(2026, 1, 1),
        clientFotoId: const Value('client-offline'),
      ),
    );

    await kunden();
    await notifier().fotoSync;

    final komponente = anlageMitId(
      await kunden(),
      'anlage-1',
    ).komponenten.single;

    expect(komponente.fotos.single.serverFotoId, isNotNull);
  });

  test(
    'gelöschtes Server-Foto erscheint nach Aktualisieren nicht erneut',
    () async {
      final eigener = containerMit(
        FakeApiClient(snapshot: snapshotMitServerFoto()),
      );
      final notifierEigen = eigener.read(kundenProvider.notifier);

      await eigener.read(kundenProvider.future);
      await notifierEigen.fotoSync;

      var komponente = anlageMitId(
        await eigener.read(kundenProvider.future),
        'anlage-1',
      ).komponenten.single;

      await notifierEigen.fotoLoeschen(komponente.fotos.single.id!);

      komponente = anlageMitId(
        await eigener.read(kundenProvider.future),
        'anlage-1',
      ).komponenten.single;
      expect(komponente.fotos, isEmpty);

      await notifierEigen.aktualisieren();

      komponente = anlageMitId(
        await eigener.read(kundenProvider.future),
        'anlage-1',
      ).komponenten.single;
      expect(komponente.fotos, isEmpty);
    },
  );

  test('löscht Komponenten, Anlagen und Bereiche', () async {
    final kundenId = await neuenKundenAnlegen();
    final ids = await bereichUndAnlageAnlegen(kundenId);
    await notifier().komponenteHinzufuegen(
      ids.anlageId,
      const AnlagenKomponente(name: 'Motor', nummer: 'M-1', beschreibung: ''),
    );

    final komponenteId = anlageMitId(
      await kunden(),
      ids.anlageId,
    ).komponenten.single.id!;

    await notifier().komponenteLoeschen(komponenteId);
    expect(anlageMitId(await kunden(), ids.anlageId).komponenten, isEmpty);

    await notifier().anlageLoeschen(ids.anlageId);
    expect(
      findeBereich(await kunden(), ids.bereichId)!.bereich.anlagen,
      isEmpty,
    );

    await notifier().bereichLoeschen(kundenId, ids.bereichId);
    expect(findeKunde(await kunden(), kundenId)!.bereiche, isEmpty);
  });

  test('löscht einen Kunden komplett samt Bereichen, Anlagen und '
      'Komponenten', () async {
    final kundenId = await neuenKundenAnlegen();
    final ids = await bereichUndAnlageAnlegen(kundenId);

    await notifier().komponenteHinzufuegen(
      ids.anlageId,
      const AnlagenKomponente(name: 'Motor', nummer: 'M-1', beschreibung: ''),
    );
    await notifier().anlageFotoUebernehmen(ids.anlageId, '/tmp/foto.jpg');

    expect(fotoService.pfade.containsKey(ids.anlageId), isTrue);

    await notifier().kundeLoeschen(kundenId);

    expect(findeKunde(await kunden(), kundenId), isNull);
    expect(findeBereich(await kunden(), ids.bereichId), isNull);
    expect(fotoService.pfade.containsKey(ids.anlageId), isFalse);
  });
}
