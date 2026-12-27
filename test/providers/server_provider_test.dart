import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/providers/server_provider.dart';
import 'package:wartungs_app/services/api_client.dart';

ProviderContainer _container({required bool nurHttps, String? gespeichert}) {
  return ProviderContainer.test(
    overrides: [
      serverUrlStoreProvider.overrideWithValue(
        InMemoryServerUrlStore(gespeichert),
      ),
      nurHttpsProvider.overrideWithValue(nurHttps),
    ],
  );
}

void main() {
  test('ohne HTTPS-Zwang wird eine http-Adresse gespeichert', () async {
    final container = _container(nurHttps: false);

    final url = await container
        .read(serverUrlProvider.notifier)
        .speichern('http://192.168.178.24:3000');

    expect(url, 'http://192.168.178.24:3000');
  });

  test('mit HTTPS-Zwang wird eine http-Adresse abgelehnt', () async {
    final container = _container(nurHttps: true);

    await expectLater(
      container
          .read(serverUrlProvider.notifier)
          .speichern('http://192.168.178.24:3000'),
      throwsA(isA<FormatException>()),
    );
  });

  test(
    'mit HTTPS-Zwang wird eine https-Adresse normalisiert gespeichert',
    () async {
      final container = _container(nurHttps: true);

      final url = await container
          .read(serverUrlProvider.notifier)
          .speichern('https://wartung.example.com/');

      expect(url, 'https://wartung.example.com');
    },
  );

  test('gespeicherte http-Adresse wird im Release nicht verwendet', () async {
    final container = _container(
      nurHttps: true,
      gespeichert: 'http://alt.local:3000',
    );

    expect(await container.read(serverUrlProvider.future), apiBasisUrl);
  });

  test('gespeicherte https-Adresse wird verwendet', () async {
    final container = _container(
      nurHttps: true,
      gespeichert: 'https://wartung.example.com/',
    );

    expect(
      await container.read(serverUrlProvider.future),
      'https://wartung.example.com',
    );
  });
}
