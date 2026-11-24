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
  int _zaehler = 0;

  @override
  Future<Map<String, dynamic>> snapshot() async => _snapshot;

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

      return {
        'komponente': {
          ...alt,
          'id': komponentenId,
          'status': koerper['neuerStatus'],
          'erstelltVon': alt['erstelltVon'] ?? testBenutzer.id,
          'revision': revision is int ? revision + 1 : 2,
        },
        'historie': {'id': 'historie-1'},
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
        final art = operation['operation'];
        final entityId = operation['entityId'];
        final payload = operation['payload'];
        final neueId = art == 'delete'
            ? entityId
            : (payload is Map && payload['id'] != null
                  ? payload['id']
                  : 'server-${clientOpId ?? _zaehler++}');

        ergebnisse.add({
          'clientOpId': clientOpId,
          'status': 'applied',
          'serverRevision': 2,
          'serverPayload': {
            if (payload is Map) ...payload,
            'id': neueId,
            'revision': 2,
          },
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
  Future<void> delete(String pfad, {Map<String, dynamic>? koerper}) async {}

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
