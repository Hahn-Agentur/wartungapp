import 'dart:typed_data';

import 'package:wartungs_app/models/benutzer.dart';
import 'package:wartungs_app/services/api_client.dart';

const testBenutzer = Benutzer(
  id: 'benutzer-1',
  name: 'Test Admin',
  email: 'admin@test.local',
  rolle: BenutzerRolle.admin,
);

Map<String, dynamic> seedSnapshot() {
  return {
    'cursor': 3,
    'kunden': [
      {
        'id': 'kunde-1',
        'name': 'Muster Industrie GmbH',
        'nummer': 'K-1001',
        'adresse': 'Industriestraße 12',
        'ansprechpartner': 'Max Mustermann',
        'telefon': '0721 123456',
        'email': 'info@muster.de',
        'revision': 1,
      },
      {
        'id': 'kunde-2',
        'name': 'Technik Beispiel GmbH',
        'nummer': 'K-1002',
        'adresse': 'Gewerbepark 5',
        'ansprechpartner': 'Thomas Beispiel',
        'telefon': '07222 987654',
        'email': 'technik@beispiel.de',
        'revision': 1,
      },
    ],
    'bereiche': [
      {
        'id': 'bereich-1',
        'kundenId': 'kunde-1',
        'name': 'Produktion',
        'beschreibung': 'Halle 1',
        'revision': 1,
      },
      {
        'id': 'bereich-2',
        'kundenId': 'kunde-2',
        'name': 'Lager',
        'beschreibung': '',
        'revision': 1,
      },
    ],
    'anlagen': [
      {
        'id': 'anlage-1',
        'bereicheId': 'bereich-1',
        'name': 'Hydraulikpresse',
        'nummer': 'A-100',
        'typ': 'Presse',
        'beschreibung': '',
        'revision': 1,
      },
      {
        'id': 'anlage-2',
        'bereicheId': 'bereich-2',
        'name': 'Gabelstapler',
        'nummer': 'A-200',
        'typ': 'Fahrzeug',
        'beschreibung': '',
        'revision': 1,
      },
    ],
    'komponenten': [
      {
        'id': 'komponente-1',
        'anlagenId': 'anlage-1',
        'name': 'Hydraulikpumpe',
        'nummer': 'K-01',
        'stueckzahl': 2,
        'beschreibung': 'Hauptpumpe',
        'status': 'inOrdnung',
        'revision': 1,
        'eigenschaften': {'Innendurchmesser': '30', 'Länge': '120'},
      },
      {
        'id': 'komponente-2',
        'anlagenId': 'anlage-2',
        'name': 'Bremse',
        'nummer': 'K-02',
        'stueckzahl': 1,
        'beschreibung': '',
        'status': 'nichtInOrdnung',
        'revision': 1,
      },
    ],
    'wartungshistorie': [],
    'fotos': [],
  };
}

class FakeApiClient extends ApiClient {
  FakeApiClient({Map<String, dynamic>? snapshot})
    : _snapshot = snapshot ?? seedSnapshot(),
      super(baseUrl: 'http://fake.local', tokenStore: InMemoryTokenStore());

  final Map<String, dynamic> _snapshot;
  final Map<String, Map<String, dynamic>> _erstellteKomponenten = {};
  final List<Map<String, dynamic>> _benutzer = [
    {
      'id': 'benutzer-1',
      'name': 'Test Admin',
      'email': 'admin@test.local',
      'rolle': 'admin',
      'aktiv': true,
    },
    {
      'id': 'techniker-1',
      'name': 'Test Techniker',
      'email': 'techniker@test.local',
      'rolle': 'techniker',
      'aktiv': true,
    },
  ];
  final List<Map<String, dynamic>> _wartungen = [
    {
      'id': 'wartung-1',
      'kundenId': 'kunde-1',
      'bereichId': 'bereich-1',
      'technikerId': 'techniker-1',
      'titel': 'Jahreswartung',
      'beschreibung': '',
      'startDatum': '2026-01-01',
      'endDatum': '2026-01-31',
      'status': 'geplant',
      'revision': 1,
    },
  ];
  final List<Map<String, dynamic>> _historie = [];
  final List<Map<String, dynamic>> _berichte = [];
  final List<Map<String, dynamic>> _anlagentypen = [
    {
      'id': 'anlagentyp-1',
      'name': 'Rollenbahn',
      'beschreibung': 'Fördertechnik',
      'vorlageId': null,
      'revision': 1,
      'komponenten': [
        {
          'id': 'atk-1',
          'name': 'Motor',
          'nummer': '',
          'stueckzahl': 1,
          'beschreibung': '',
        },
        {
          'id': 'atk-2',
          'name': 'Antriebskette',
          'nummer': '',
          'stueckzahl': 2,
          'beschreibung': '',
        },
        {
          'id': 'atk-3',
          'name': 'Transportrollen',
          'nummer': '',
          'stueckzahl': 12,
          'beschreibung': '',
        },
      ],
    },
  ];
  final List<Map<String, dynamic>> _komponentenvorlagen = [
    {
      'id': 'kompv-1',
      'name': 'Antriebswelle',
      'beschreibung': 'Welle mit Passfeder',
      'revision': 1,
      'felder': [
        {
          'id': 'kvf-1',
          'name': 'Länge',
          'typ': 'zahl',
          'optionen': <String>[],
          'muster': '500',
        },
        {
          'id': 'kvf-2',
          'name': 'Durchmesser',
          'typ': 'zahl',
          'optionen': <String>[],
          'muster': '40',
        },
        {
          'id': 'kvf-3',
          'name': 'Werkstoff',
          'typ': 'auswahl',
          'optionen': ['Stahl', 'Edelstahl'],
          'muster': 'Stahl',
        },
      ],
    },
  ];
  int _zaehler = 0;

  /// Legt einen Bericht direkt im Fake an (Vorbelegung für Tests).
  void seedBericht(Map<String, dynamic> bericht) => _berichte.add(bericht);

  /// Antwort für den nächsten Delta-Sync (durch Tests steuerbar).
  List<Map<String, dynamic>> syncChangesAntwort = const [];

  /// Antwort für `/api/plan-symbole` (durch Tests steuerbar).
  List<Map<String, dynamic>> planSymboleAntwort = const [];
  int? letzterChangesCursor;
  int snapshotAufrufe = 0;

  @override
  Future<Map<String, dynamic>> snapshot() async {
    snapshotAufrufe++;
    return _snapshot;
  }

  @override
  Future<Map<String, dynamic>> syncChanges({
    required int since,
    int limit = 200,
  }) async {
    letzterChangesCursor = since;

    var maxSeq = since;
    for (final change in syncChangesAntwort) {
      final seq = change['seq'];
      if (seq is int && seq > maxSeq) maxSeq = seq;
    }

    return {
      'changes': syncChangesAntwort,
      'nextCursor': maxSeq,
      'hasMore': false,
    };
  }

  @override
  Future<Map<String, dynamic>> getJson(String pfad) async {
    if (pfad.startsWith('/api/berichte/')) {
      final id = pfad.split('/').last;

      for (final eintrag in _berichte) {
        if (eintrag['id'] == id) return Map<String, dynamic>.of(eintrag);
      }

      throw const ApiException(404, 'Bericht nicht gefunden');
    }

    if (pfad == '/api/statistik') {
      return const {
        'kundenGesamt': 2,
        'anlagenGesamt': 2,
        'anlagenMitStoerungen': 1,
        'technikerGesamt': 1,
        'komponentenGesamt': 2,
      };
    }

    return super.getJson(pfad);
  }

  @override
  Future<Uint8List> getBytes(String pfad) async {
    _zaehler++;
    return Uint8List.fromList(const [1, 2, 3, 4]);
  }

  @override
  Future<List<Map<String, dynamic>>> getJsonListe(String pfad) async {
    final uri = Uri.parse('http://fake.local$pfad');

    if (uri.path == '/api/benutzer') {
      return [
        for (final eintrag in _benutzer) Map<String, dynamic>.of(eintrag),
      ];
    }

    if (uri.path == '/api/wartungen') {
      return [
        for (final eintrag in _wartungen) Map<String, dynamic>.of(eintrag),
      ];
    }

    if (uri.path == '/api/anlagentypen') {
      return [
        for (final eintrag in _anlagentypen) Map<String, dynamic>.of(eintrag),
      ];
    }

    if (uri.path == '/api/komponentenvorlagen') {
      return [
        for (final eintrag in _komponentenvorlagen)
          Map<String, dynamic>.of(eintrag),
      ];
    }

    if (uri.path == '/api/berichte') {
      final kundeId = uri.queryParameters['kundeId'];
      final von = DateTime.tryParse(uri.queryParameters['von'] ?? '');
      final bis = DateTime.tryParse(uri.queryParameters['bis'] ?? '');

      final liste = <Map<String, dynamic>>[];

      for (final eintrag in _berichte) {
        if (kundeId != null && eintrag['kundeId'] != kundeId) continue;

        final erstellt = DateTime.tryParse('${eintrag['erstelltAm']}');
        if (von != null && (erstellt == null || erstellt.isBefore(von))) {
          continue;
        }
        if (bis != null && (erstellt == null || !erstellt.isBefore(bis))) {
          continue;
        }

        // Wie der Server: Liste ohne den großen `daten`-Block.
        liste.add({...eintrag}..remove('daten'));
      }

      // Neueste zuerst.
      liste.sort((a, b) {
        final aZeit = DateTime.tryParse('${a['erstelltAm']}') ?? DateTime(2000);
        final bZeit = DateTime.tryParse('${b['erstelltAm']}') ?? DateTime(2000);
        return bZeit.compareTo(aZeit);
      });

      return liste;
    }

    if (uri.path == '/api/wartungshistorie') {
      final wartungId = uri.queryParameters['wartungId'];
      if (wartungId != null) {
        return [
          for (final eintrag in _historie)
            if (eintrag['wartungId'] == wartungId)
              Map<String, dynamic>.of(eintrag),
        ];
      }
    }

    if (uri.path == '/api/anlagenplaene') {
      if (uri.queryParameters['bereichId'] != 'bereich-1') return const [];

      return [
        {
          'id': 'plan-1',
          'bereichId': 'bereich-1',
          'name': 'Produktion – Anlagenplan',
          'breite': 420,
          'hoehe': 297,
          'raster': 10,
          'revision': 1,
        },
      ];
    }

    if (uri.path == '/api/plan-elemente') {
      if (uri.queryParameters['planId'] != 'plan-1') return const [];

      return [
        {
          'id': 'planelement-1',
          'planId': 'plan-1',
          'anlagenId': 'anlage-1',
          'geometrie': {
            'primitive': [
              {
                'typ': 'rechteck',
                'x': 0.04,
                'y': 0.08,
                'breite': 0.92,
                'hoehe': 0.84,
              },
            ],
          },
          'x': 30,
          'y': 30,
          'breite': 120,
          'hoehe': 70,
          'rotation': 0,
          'zIndex': 1,
          'revision': 1,
        },
      ];
    }

    if (uri.path == '/api/wartungshistorie') {
      final anlagenId = uri.queryParameters['anlageId'];
      final kundenId = uri.queryParameters['kundenId'];

      if (anlagenId != 'anlage-1' && kundenId != 'kunde-1') return const [];

      return [
        {
          'id': 'historie-2',
          'kundenId': 'kunde-1',
          'bereichId': 'bereich-1',
          'anlageId': 'anlage-1',
          'komponenteId': 'komponente-1',
          'alterStatus': 'inOrdnung',
          'neuerStatus': 'nichtInOrdnung',
          'technikerId': 'benutzer-1',
          'technikerName': 'Test Admin',
          'bemerkung': 'Leckage festgestellt',
          'ereignetAm': '2026-11-23T10:00:00.000Z',
          'erstelltAm': '2026-11-23T10:00:00.000Z',
          'kundeName': 'Muster Industrie GmbH',
          'bereichName': 'Produktion',
          'anlageName': 'Hydraulikpresse',
          'elementBezeichnung': '',
          'komponenteName': 'Hydraulikpumpe',
          'komponenteNummer': 'K-01',
        },
        {
          'id': 'historie-1',
          'kundenId': 'kunde-1',
          'bereichId': 'bereich-1',
          'anlageId': 'anlage-1',
          'komponenteId': 'komponente-1',
          'alterStatus': 'inBeobachtung',
          'neuerStatus': 'inOrdnung',
          'technikerId': 'benutzer-1',
          'technikerName': 'Test Admin',
          'bemerkung': 'Behoben',
          'ereignetAm': '2026-11-22T09:00:00.000Z',
          'erstelltAm': '2026-11-22T09:00:00.000Z',
          'kundeName': 'Muster Industrie GmbH',
          'bereichName': 'Produktion',
          'anlageName': 'Hydraulikpresse',
          'elementBezeichnung': '',
          'komponenteName': 'Hydraulikpumpe',
          'komponenteNummer': 'K-01',
        },
      ];
    }

    if (uri.path == '/api/plan-symbole') {
      if (planSymboleAntwort.isNotEmpty) {
        return [
          for (final eintrag in planSymboleAntwort)
            Map<String, dynamic>.of(eintrag),
        ];
      }

      return [
        {
          'id': 'symbol-1',
          'schluessel': 'rollenbahn',
          'name': 'Rollenbahn',
          'kategorie': 'Fördertechnik',
          'geometrie': {
            'primitive': [
              {
                'typ': 'rechteck',
                'x': 0.04,
                'y': 0.08,
                'breite': 0.92,
                'hoehe': 0.84,
              },
            ],
          },
          'standardBreite': 140,
          'standardHoehe': 35,
          'empfohlenerAnlagentyp': 'Rollenbahn',
          'revision': 1,
        },
      ];
    }

    return const [];
  }

  @override
  Future<Map<String, dynamic>> postMultipart(
    String pfad, {
    required String dateiFeld,
    required String dateiPfad,
    Map<String, String> felder = const {},
  }) async {
    _zaehler++;

    return {
      'id': 'foto-$_zaehler',
      'dateiUrl': '/api/fotos/foto-$_zaehler/datei',
      ...felder,
    };
  }

  @override
  Future<Map<String, dynamic>> postJson(
    String pfad,
    Map<String, dynamic> koerper,
  ) async {
    if (pfad == '/api/berichte') {
      _zaehler++;
      final eintrag = <String, dynamic>{
        'revision': 1,
        'erstelltVon': testBenutzer.id,
        ...koerper,
        'id': 'bericht-$_zaehler',
      };
      _berichte.add(eintrag);
      return eintrag;
    }

    if (pfad == '/api/anlagentypen') {
      _zaehler++;
      final eintrag = {
        'id': 'anlagentyp-neu-$_zaehler',
        'revision': 1,
        'vorlageId': null,
        ...koerper,
      };
      _anlagentypen.add(eintrag);
      return eintrag;
    }

    if (pfad == '/api/wartungen') {
      _zaehler++;
      final eintrag = {
        'id': 'wartung-$_zaehler',
        'revision': 1,
        'status': 'geplant',
        ...koerper,
      };
      _wartungen.add(eintrag);
      return eintrag;
    }

    if (pfad.startsWith('/api/wartungen/') && pfad.endsWith('/status')) {
      final id = pfad.split('/')[3];
      final index = _wartungen.indexWhere((eintrag) => eintrag['id'] == id);
      final eintrag = Map<String, dynamic>.of(
        index >= 0 ? _wartungen[index] : {'id': id},
      );
      eintrag['status'] = koerper['status'];

      if (index >= 0) _wartungen[index] = eintrag;
      return eintrag;
    }

    if (pfad == '/api/benutzer') {
      _zaehler++;
      final eintrag = {
        'id': 'benutzer-$_zaehler',
        'name': koerper['name'],
        'email': koerper['email'],
        'rolle': koerper['rolle'],
        'aktiv': true,
      };
      _benutzer.add(eintrag);
      return eintrag;
    }

    if (pfad.startsWith('/api/komponenten/') && pfad.endsWith('/status')) {
      final teile = pfad.split('/');
      final komponentenId = teile[3];
      final alt = _finde(komponentenId) ?? {};
      final revision = alt['revision'];

      final wartungId = koerper['wartungId'];
      final historieEintrag = <String, dynamic>{
        'id': 'historie-${_historie.length + 1}',
        'komponenteId': komponentenId,
        'neuerStatus': koerper['neuerStatus'],
        'bemerkung': koerper['bemerkung'],
        'ereignetAm': DateTime.now().toIso8601String(),
        'wartungId': ?wartungId,
      };
      _historie.add(historieEintrag);

      return {
        'komponente': {
          ...alt,
          'id': komponentenId,
          'status': koerper['neuerStatus'],
          'erstelltVon': alt['erstelltVon'] ?? testBenutzer.id,
          'revision': revision is int ? revision + 1 : 2,
        },
        'historie': historieEintrag,
      };
    }

    if (pfad == '/api/komponenten') {
      _zaehler++;
      final id = 'komponenten-$_zaehler';
      final antwort = {
        'id': id,
        'revision': 1,
        'status': 'inOrdnung',
        'erstelltVon': testBenutzer.id,
        ...koerper,
      };

      _erstellteKomponenten[id] = antwort;
      return antwort;
    }

    if (pfad == '/api/sync/push') {
      final operationen = koerper['operationen'];
      final liste = operationen is List ? operationen : const [];
      final ergebnisse = <Map<String, dynamic>>[];

      for (final operation in liste) {
        if (operation is! Map) continue;

        final clientOpId = operation['clientOpId'];
        final entity = operation['entity'];
        final art = operation['operation'];
        final entityId = operation['entityId'];
        final payloadRoh = operation['payload'];
        final payload = payloadRoh is Map<String, dynamic>
            ? payloadRoh
            : <String, dynamic>{};
        final baseRevision = operation['baseRevision'];

        if (entity == 'status') {
          final komponentenId = entityId is String ? entityId : '';
          final alt = _finde(komponentenId) ?? {};
          final revision = alt['revision'];
          final historieEintrag = <String, dynamic>{
            'id': 'historie-${_historie.length + 1}',
            'komponenteId': komponentenId,
            'neuerStatus': payload['neuerStatus'],
            'bemerkung': payload['bemerkung'],
            'ereignetAm': DateTime.now().toIso8601String(),
            'wartungId': payload['wartungId'],
          };
          _historie.add(historieEintrag);

          ergebnisse.add({
            'clientOpId': clientOpId,
            'status': 'applied',
            'serverPayload': {
              'komponente': {
                ...alt,
                'id': komponentenId,
                'status': payload['neuerStatus'],
                'erstelltVon': alt['erstelltVon'] ?? testBenutzer.id,
                'revision': revision is int ? revision + 1 : 2,
              },
              'historie': historieEintrag,
            },
          });
          continue;
        }

        final id = entityId is String && entityId.isNotEmpty
            ? entityId
            : (payload['id'] ?? 'server-${clientOpId ?? _zaehler++}');

        final revision = art == 'create'
            ? 1
            : (baseRevision is int ? baseRevision + 1 : 2);

        final serverPayload = <String, dynamic>{
          ...payload,
          'id': id,
          'revision': revision,
          if (entity == 'komponente' && art == 'create') ...{
            'status': payload['status'] ?? 'inOrdnung',
            'erstelltVon': testBenutzer.id,
          },
        };

        // Neu erstellte Komponenten merken, damit spätere Operationen
        // (z. B. Statuswechsel) sie finden.
        if (entity == 'komponente' && art == 'create') {
          _erstellteKomponenten[id] = serverPayload;
        }

        ergebnisse.add({
          'clientOpId': clientOpId,
          'status': 'applied',
          'serverRevision': revision,
          'serverPayload': serverPayload,
        });
      }

      return {'ergebnisse': ergebnisse};
    }

    _zaehler++;
    final id = '${pfad.split('/').last}-$_zaehler';

    return {'id': id, 'revision': 1, 'status': 'inOrdnung', ...koerper};
  }

  @override
  Future<Map<String, dynamic>> patchJson(
    String pfad,
    Map<String, dynamic> koerper,
  ) async {
    if (pfad.startsWith('/api/anlagentypen/')) {
      final id = pfad.split('/').last;
      final index = _anlagentypen.indexWhere((eintrag) => eintrag['id'] == id);

      if (index < 0) {
        throw const ApiException(404, 'Anlagentyp nicht gefunden');
      }

      final eintrag = <String, dynamic>{'revision': 2, ...koerper, 'id': id};
      _anlagentypen[index] = eintrag;
      return eintrag;
    }

    if (pfad.startsWith('/api/wartungen/')) {
      final id = pfad.split('/').last;
      final index = _wartungen.indexWhere((eintrag) => eintrag['id'] == id);

      if (index < 0) throw const ApiException(404, 'Wartung nicht gefunden');

      final eintrag = Map<String, dynamic>.of(_wartungen[index]);

      for (final schluessel in [
        'kundenId',
        'bereichId',
        'technikerId',
        'titel',
        'beschreibung',
        'startDatum',
        'endDatum',
      ]) {
        if (koerper.containsKey(schluessel)) {
          eintrag[schluessel] = koerper[schluessel];
        }
      }

      final revision = eintrag['revision'];
      eintrag['revision'] = revision is int ? revision + 1 : 2;
      _wartungen[index] = eintrag;
      return eintrag;
    }

    if (pfad.startsWith('/api/benutzer/')) {
      final id = pfad.split('/').last;
      final index = _benutzer.indexWhere((eintrag) => eintrag['id'] == id);

      if (index < 0) {
        throw const ApiException(404, 'Benutzer nicht gefunden');
      }

      final eintrag = Map<String, dynamic>.of(_benutzer[index]);

      if (koerper.containsKey('name')) eintrag['name'] = koerper['name'];
      if (koerper.containsKey('rolle')) eintrag['rolle'] = koerper['rolle'];
      if (koerper.containsKey('aktiv')) eintrag['aktiv'] = koerper['aktiv'];

      _benutzer[index] = eintrag;
      return eintrag;
    }

    final id = pfad.split('/').last;
    final alt = _finde(id);
    final revision = alt?['revision'];
    final aktualisiert = {
      ...?alt,
      ...koerper,
      'id': id,
      'revision': revision is int ? revision + 1 : 2,
    };

    if (_erstellteKomponenten.containsKey(id)) {
      _erstellteKomponenten[id] = aktualisiert;
    }

    return aktualisiert;
  }

  @override
  Future<void> delete(String pfad, {Map<String, dynamic>? koerper}) async {
    if (pfad.startsWith('/api/berichte/')) {
      final id = pfad.split('/').last;
      _berichte.removeWhere((eintrag) => eintrag['id'] == id);
    }

    if (pfad.startsWith('/api/anlagentypen/')) {
      final id = pfad.split('/').last;
      _anlagentypen.removeWhere((eintrag) => eintrag['id'] == id);
    }

    if (pfad.startsWith('/api/wartungen/')) {
      final id = pfad.split('/').last;
      _wartungen.removeWhere((eintrag) => eintrag['id'] == id);
    }
  }

  @override
  Future<LoginErgebnis> anmelden(String email, String passwort) async {
    return const LoginErgebnis(
      tokens: AuthTokens(accessToken: 'access', refreshToken: 'refresh'),
      benutzer: testBenutzer,
    );
  }

  Map<String, dynamic>? _finde(String id) {
    final erstellt = _erstellteKomponenten[id];
    if (erstellt != null) return erstellt;

    for (final schluessel in ['kunden', 'bereiche', 'anlagen', 'komponenten']) {
      final eintraege = _snapshot[schluessel];
      if (eintraege is! List) continue;

      for (final eintrag in eintraege) {
        if (eintrag is Map<String, dynamic> && eintrag['id'] == id) {
          return eintrag;
        }
      }
    }

    return null;
  }
}
