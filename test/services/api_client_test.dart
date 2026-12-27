import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wartungs_app/services/api_client.dart';

void main() {
  group('normalisiereBasisUrl', () {
    test(
      'normalisiert https und entfernt Schrägstriche, Query und Fragment',
      () {
        expect(
          normalisiereBasisUrl(' https://wartung.example.com/api/?x=1#f '),
          'https://wartung.example.com/api',
        );
      },
    );

    test('akzeptiert http ohne HTTPS-Zwang', () {
      expect(
        normalisiereBasisUrl('http://192.168.178.24:3000'),
        'http://192.168.178.24:3000',
      );
    });

    test('lehnt http bei HTTPS-Zwang ab', () {
      expect(
        normalisiereBasisUrl('http://192.168.178.24:3000', nurHttps: true),
        isNull,
      );
    });

    test('akzeptiert https bei HTTPS-Zwang', () {
      expect(
        normalisiereBasisUrl('https://wartung.example.com', nurHttps: true),
        'https://wartung.example.com',
      );
    });

    test('lehnt ungültige Eingaben und fremde Schemata ab', () {
      expect(normalisiereBasisUrl(null), isNull);
      expect(normalisiereBasisUrl('   '), isNull);
      expect(normalisiereBasisUrl('kein-schema'), isNull);
      expect(normalisiereBasisUrl('ftp://host/pfad'), isNull);
    });
  });

  test('meldet an und speichert die Tokens', () async {
    final store = InMemoryTokenStore();
    final client = ApiClient(
      baseUrl: 'http://test.local',
      tokenStore: store,
      client: MockClient((anfrage) async {
        expect(anfrage.url.path, '/api/auth/login');
        return http.Response(
          '''
          {
            "accessToken": "access-1",
            "refreshToken": "refresh-1",
            "benutzer": {
              "id": "u1",
              "name": "Admin",
              "email": "admin@test.local",
              "rolle": "admin"
            }
          }
          ''',
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final ergebnis = await client.anmelden('admin@test.local', 'geheim');

    expect(ergebnis.benutzer.name, 'Admin');
    expect(await store.leseAccessToken(), 'access-1');
    expect(await store.leseRefreshToken(), 'refresh-1');
  });

  test('übersetzt HTTP-Fehler in ApiException', () async {
    final client = ApiClient(
      baseUrl: 'http://test.local',
      tokenStore: InMemoryTokenStore(),
      client: MockClient(
        (_) async =>
            http.Response('{"error":"E-Mail oder Passwort ist falsch"}', 401),
      ),
    );

    await expectLater(
      client.anmelden('admin@test.local', 'falsch'),
      throwsA(
        isA<ApiException>()
            .having((fehler) => fehler.statusCode, 'statusCode', 401)
            .having(
              (fehler) => fehler.message,
              'message',
              'E-Mail oder Passwort ist falsch',
            ),
      ),
    );
  });

  test('bricht nach dem konfigurierten Timeout ab', () async {
    final client = ApiClient(
      baseUrl: 'http://192.168.1.10:3000',
      tokenStore: InMemoryTokenStore(),
      dauer: const Duration(milliseconds: 20),
      client: MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 300));
        return http.Response('{}', 200);
      }),
    );

    await expectLater(
      client.gesundheitPruefen(),
      throwsA(
        isA<ApiException>()
            .having((fehler) => fehler.statusCode, 'statusCode', 0)
            .having(
              (fehler) => fehler.message,
              'message',
              contains('Zeitüberschreitung'),
            )
            .having(
              (fehler) => fehler.message,
              'message',
              contains('192.168.1.10:3000'),
            ),
      ),
    );
  });

  test('meldet einen nicht erreichbaren Server verständlich', () async {
    final client = ApiClient(
      baseUrl: 'http://192.168.1.10:3000',
      tokenStore: InMemoryTokenStore(),
      client: MockClient(
        (_) async => throw const SocketException('Connection refused'),
      ),
    );

    await expectLater(
      client.gesundheitPruefen(),
      throwsA(
        isA<ApiException>()
            .having(
              (fehler) => fehler.message,
              'message',
              contains('Server nicht erreichbar'),
            )
            .having((fehler) => fehler.message, 'message', contains('http://')),
      ),
    );
  });

  test('prüft den Health-Endpunkt', () async {
    final client = ApiClient(
      baseUrl: 'http://test.local',
      tokenStore: InMemoryTokenStore(),
      client: MockClient((anfrage) async {
        expect(anfrage.url.path, '/health');
        return http.Response('{"status":"ok"}', 200);
      }),
    );

    expect(await client.gesundheitPruefen(), isTrue);
  });
}
