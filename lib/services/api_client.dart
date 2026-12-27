import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../models/benutzer.dart';

/// Basis-URL der API.
///
/// Für den Android-Emulator zeigt `10.0.2.2` auf den Host-Rechner.
/// Auf einem echten Tablet beim Start überschreiben:
/// `flutter run --dart-define=API_BASE_URL=http://192.168.178.24:3000`
///
/// Die URL kann zusätzlich direkt in der App (Login-Screen) geändert und
/// dauerhaft gespeichert werden; sie überstimmt diesen Startwert.
const String apiBasisUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:3000',
);

/// Prüft und normalisiert eine vom Benutzer eingegebene Server-URL.
///
/// Liefert `null`, wenn die Eingabe keine gültige HTTP(S)-Adresse ist.
/// Mit [nurHttps] werden unverschlüsselte `http://`-Adressen abgelehnt; im
/// Release-Build wird das über `nurHttpsProvider` erzwungen, damit keine
/// Zugangsdaten im Klartext übertragen werden.
/// Entfernt Leerzeichen, abschließende Schrägstriche sowie Query/Fragment.
String? normalisiereBasisUrl(String? eingabe, {bool nurHttps = false}) {
  final text = eingabe?.trim();
  if (text == null || text.isEmpty) return null;

  final uri = Uri.tryParse(text);
  if (uri == null || uri.host.isEmpty) return null;
  if (uri.scheme != 'http' && uri.scheme != 'https') return null;
  if (nurHttps && uri.scheme != 'https') return null;

  var pfad = uri.path;
  while (pfad.endsWith('/')) {
    pfad = pfad.substring(0, pfad.length - 1);
  }

  final port = uri.hasPort ? ':${uri.port}' : '';
  return '${uri.scheme}://${uri.host}$port$pfad';
}

abstract class ServerUrlStore {
  Future<String?> lese();
  Future<void> speichere(String url);
}

class SecureServerUrlStore implements ServerUrlStore {
  const SecureServerUrlStore();

  static const _speicher = FlutterSecureStorage();
  static const _key = 'wartung_api_base_url';

  @override
  Future<String?> lese() => _speicher.read(key: _key);

  @override
  Future<void> speichere(String url) => _speicher.write(key: _key, value: url);
}

/// Nicht-persistenter Store für Tests und Vorschauen.
class InMemoryServerUrlStore implements ServerUrlStore {
  InMemoryServerUrlStore([this._url]);

  String? _url;

  @override
  Future<String?> lese() async => _url;

  @override
  Future<void> speichere(String url) async {
    _url = url;
  }
}

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message, [this.details]);

  final int statusCode;
  final String message;
  final Object? details;

  bool get istKonflikt => statusCode == 409;
  bool get istUnautorisiert => statusCode == 401;

  @override
  String toString() => message;
}

class AuthTokens {
  const AuthTokens({required this.accessToken, required this.refreshToken});

  final String accessToken;
  final String refreshToken;
}

class LoginErgebnis {
  const LoginErgebnis({required this.tokens, required this.benutzer});

  final AuthTokens tokens;
  final Benutzer benutzer;
}

abstract class TokenStore {
  Future<String?> leseAccessToken();
  Future<String?> leseRefreshToken();
  Future<void> speichere(AuthTokens tokens);
  Future<void> loesche();
}

class SecureTokenStore implements TokenStore {
  const SecureTokenStore();

  static const _speicher = FlutterSecureStorage();

  static const _accessKey = 'wartung_access_token';
  static const _refreshKey = 'wartung_refresh_token';

  @override
  Future<String?> leseAccessToken() => _speicher.read(key: _accessKey);

  @override
  Future<String?> leseRefreshToken() => _speicher.read(key: _refreshKey);

  @override
  Future<void> speichere(AuthTokens tokens) async {
    await _speicher.write(key: _accessKey, value: tokens.accessToken);
    await _speicher.write(key: _refreshKey, value: tokens.refreshToken);
  }

  @override
  Future<void> loesche() async {
    await _speicher.delete(key: _accessKey);
    await _speicher.delete(key: _refreshKey);
  }
}

class InMemoryTokenStore implements TokenStore {
  AuthTokens? _tokens;

  @override
  Future<String?> leseAccessToken() async => _tokens?.accessToken;

  @override
  Future<String?> leseRefreshToken() async => _tokens?.refreshToken;

  @override
  Future<void> speichere(AuthTokens tokens) async {
    _tokens = tokens;
  }

  @override
  Future<void> loesche() async {
    _tokens = null;
  }
}

class ApiClient {
  ApiClient({
    required this.baseUrl,
    required this.tokenStore,
    http.Client? client,
    this.dauer = const Duration(seconds: 10),
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final TokenStore tokenStore;
  final Duration dauer;
  final http.Client _client;

  Future<bool>? _laufendeErneuerung;

  Uri _uri(String pfad) =>
      Uri.parse('${baseUrl.replaceFirst(RegExp(r'/$'), '')}$pfad');

  /// Bild-MIME-Typ anhand der Dateiendung (Fallback: `image/jpeg`).
  static String _mimeFuerPfad(String pfad) {
    final punkt = pfad.lastIndexOf('.');
    final endung = punkt >= 0 ? pfad.substring(punkt).toLowerCase() : '';

    return switch (endung) {
      '.png' => 'image/png',
      '.webp' => 'image/webp',
      '.heic' || '.heif' => 'image/heic',
      _ => 'image/jpeg',
    };
  }

  void close() => _client.close();

  Future<LoginErgebnis> anmelden(String email, String passwort) async {
    final antwort = await _geschuetzt(
      () => _client.post(
        _uri('/api/auth/login'),
        headers: const {'content-type': 'application/json'},
        body: jsonEncode({'email': email, 'passwort': passwort}),
      ),
    );
    final daten = _werteOderFehler(antwort);
    final tokens = AuthTokens(
      accessToken: _text(daten['accessToken'], 'accessToken'),
      refreshToken: _text(daten['refreshToken'], 'refreshToken'),
    );

    await tokenStore.speichere(tokens);

    return LoginErgebnis(
      tokens: tokens,
      benutzer: Benutzer.ausApi(_map(daten['benutzer'])),
    );
  }

  Future<Benutzer> aktuellerBenutzer() async {
    final daten = await getJson('/api/me');
    return Benutzer.ausApi(daten);
  }

  Future<Map<String, dynamic>> snapshot() => getJson('/api/sync/snapshot');

  /// Lädt Änderungen seit dem Cursor [since] (Delta-Sync).
  Future<Map<String, dynamic>> syncChanges({
    required int since,
    int limit = 200,
  }) => getJson('/api/sync/changes?since=$since&limit=$limit');

  Future<bool> gesundheitPruefen() async {
    final antwort = await _geschuetzt(() => _client.get(_uri('/health')));

    return antwort.statusCode >= 200 && antwort.statusCode < 300;
  }

  Future<Map<String, dynamic>> getJson(String pfad) async {
    final antwort = await _authentifiziert('GET', pfad);
    return _werteOderFehler(antwort);
  }

  Future<List<Map<String, dynamic>>> getJsonListe(String pfad) async {
    final antwort = await _authentifiziert('GET', pfad);
    return _listeOderFehler(antwort);
  }

  /// Lädt eine geschützte Datei (z. B. ein Server-Foto) als Rohdaten.
  Future<Uint8List> getBytes(String pfad) async {
    final antwort = await _authentifiziert('GET', pfad);

    if (antwort.statusCode < 200 || antwort.statusCode >= 300) {
      final daten = _dekodiere(antwort);
      final nachricht = daten['error'];
      throw ApiException(
        antwort.statusCode,
        nachricht is String ? nachricht : 'Fehler ${antwort.statusCode}',
      );
    }

    return antwort.bodyBytes;
  }

  Future<Map<String, dynamic>> postJson(
    String pfad,
    Map<String, dynamic> koerper,
  ) async {
    final antwort = await _authentifiziert('POST', pfad, koerper: koerper);
    return _werteOderFehler(antwort);
  }

  Future<Map<String, dynamic>> patchJson(
    String pfad,
    Map<String, dynamic> koerper,
  ) async {
    final antwort = await _authentifiziert('PATCH', pfad, koerper: koerper);
    return _werteOderFehler(antwort);
  }

  Future<void> delete(String pfad, {Map<String, dynamic>? koerper}) async {
    final antwort = await _authentifiziert('DELETE', pfad, koerper: koerper);
    _werteOderFehler(antwort);
  }

  Future<Map<String, dynamic>> postMultipart(
    String pfad, {
    required String dateiFeld,
    required String dateiPfad,
    Map<String, String> felder = const {},
  }) async {
    var token = await tokenStore.leseAccessToken();

    if (token == null) {
      throw const ApiException(401, 'Nicht angemeldet');
    }

    Future<http.Response> senden(String? aktuellerToken) async {
      final anfrage = http.MultipartRequest('POST', _uri(pfad));

      if (aktuellerToken != null) {
        anfrage.headers['authorization'] = 'Bearer $aktuellerToken';
      }

      anfrage.fields.addAll(felder);
      anfrage.files.add(
        await http.MultipartFile.fromPath(
          dateiFeld,
          dateiPfad,
          contentType: MediaType.parse(_mimeFuerPfad(dateiPfad)),
        ),
      );

      final gestreamt = await anfrage.send().timeout(dauer);
      return http.Response.fromStream(gestreamt);
    }

    var antwort = await _geschuetzt(() => senden(token));

    if (antwort.statusCode == 401 && await erneuereToken()) {
      token = await tokenStore.leseAccessToken();
      antwort = await _geschuetzt(() => senden(token));
    }

    return _werteOderFehler(antwort);
  }

  Future<void> abmelden() async {
    final refreshToken = await tokenStore.leseRefreshToken();

    try {
      if (refreshToken != null) {
        await _authentifiziert(
          'POST',
          '/api/auth/logout',
          koerper: {'refreshToken': refreshToken},
        );
      }
    } on ApiException {
      // Abmelden lokal trotzdem abschließen.
    } finally {
      await tokenStore.loesche();
    }
  }

  Future<void> tokensLoeschen() => tokenStore.loesche();

  Future<bool> erneuereToken() {
    final laufend = _laufendeErneuerung;
    if (laufend != null) return laufend;

    final erneuerung = _erneuereToken();
    _laufendeErneuerung = erneuerung;

    return erneuerung.whenComplete(() {
      if (identical(_laufendeErneuerung, erneuerung)) {
        _laufendeErneuerung = null;
      }
    });
  }

  Future<bool> _erneuereToken() async {
    final refreshToken = await tokenStore.leseRefreshToken();

    if (refreshToken == null) return false;

    final antwort = await _geschuetzt(
      () => _client.post(
        _uri('/api/auth/refresh'),
        headers: const {'content-type': 'application/json'},
        body: jsonEncode({'refreshToken': refreshToken}),
      ),
    );

    if (antwort.statusCode != 200) {
      await tokenStore.loesche();
      return false;
    }

    try {
      final daten = _werteOderFehler(antwort);
      await tokenStore.speichere(
        AuthTokens(
          accessToken: _text(daten['accessToken'], 'accessToken'),
          refreshToken: _text(daten['refreshToken'], 'refreshToken'),
        ),
      );
      return true;
    } on FormatException {
      await tokenStore.loesche();
      return false;
    }
  }

  Future<http.Response> _authentifiziert(
    String methode,
    String pfad, {
    Map<String, dynamic>? koerper,
  }) async {
    var token = await tokenStore.leseAccessToken();

    if (token == null) {
      throw const ApiException(401, 'Nicht angemeldet');
    }

    var antwort = await _sende(methode, pfad, token, koerper);

    if (antwort.statusCode == 401 && await erneuereToken()) {
      token = await tokenStore.leseAccessToken();
      antwort = await _sende(methode, pfad, token, koerper);
    }

    return antwort;
  }

  Future<http.Response> _sende(
    String methode,
    String pfad,
    String? token,
    Map<String, dynamic>? koerper,
  ) async {
    final kopf = <String, String>{
      if (token != null) 'authorization': 'Bearer $token',
      if (koerper != null) 'content-type': 'application/json',
    };
    final uri = _uri(pfad);
    final body = koerper == null ? null : jsonEncode(koerper);

    return _geschuetzt(
      () => switch (methode) {
        'GET' => _client.get(uri, headers: kopf),
        'POST' => _client.post(uri, headers: kopf, body: body),
        'PATCH' => _client.patch(uri, headers: kopf, body: body),
        'DELETE' => _client.delete(uri, headers: kopf, body: body),
        _ => throw ArgumentError('Unbekannte Methode: $methode'),
      },
    );
  }

  Future<http.Response> _geschuetzt(
    Future<http.Response> Function() anfrage,
  ) async {
    try {
      return await anfrage().timeout(dauer);
    } on TimeoutException {
      throw ApiException(
        0,
        'Zeitüberschreitung nach ${dauer.inSeconds} s. '
        'Server nicht erreichbar unter $baseUrl. Prüfe URL '
        '(Debug-Build: http:// statt https://), WLAN und Firewall.',
      );
    } on HandshakeException {
      throw ApiException(
        0,
        'TLS-Verbindung fehlgeschlagen. Der lokale Debug-Server spricht '
        'HTTP – verwende http:// statt https://.',
      );
    } on SocketException catch (fehler) {
      throw ApiException(
        0,
        'Server nicht erreichbar unter $baseUrl: ${fehler.message}. '
        'Prüfe, ob das Backend läuft und die URL mit http:// beginnt.',
      );
    } on http.ClientException catch (fehler) {
      throw ApiException(0, 'Verbindungsfehler zu $baseUrl: ${fehler.message}');
    }
  }

  Map<String, dynamic> _werteOderFehler(http.Response antwort) {
    final daten = _dekodiere(antwort);

    if (antwort.statusCode >= 200 && antwort.statusCode < 300) {
      return daten;
    }

    final nachricht = daten['error'];
    throw ApiException(
      antwort.statusCode,
      nachricht is String ? nachricht : 'Fehler ${antwort.statusCode}',
      daten['details'] ?? daten['serverPayload'],
    );
  }

  List<Map<String, dynamic>> _listeOderFehler(http.Response antwort) {
    final daten = _dekodiereListe(antwort);

    if (antwort.statusCode >= 200 && antwort.statusCode < 300) {
      return daten;
    }

    final fehler = _dekodiere(antwort);
    final nachricht = fehler['error'];
    throw ApiException(
      antwort.statusCode,
      nachricht is String ? nachricht : 'Fehler ${antwort.statusCode}',
      fehler['details'] ?? fehler['serverPayload'],
    );
  }

  Map<String, dynamic> _dekodiere(http.Response antwort) {
    if (antwort.bodyBytes.isEmpty) return const {};

    try {
      final wert = jsonDecode(utf8.decode(antwort.bodyBytes));
      return wert is Map<String, dynamic> ? wert : const {};
    } on FormatException {
      return const {};
    }
  }

  List<Map<String, dynamic>> _dekodiereListe(http.Response antwort) {
    if (antwort.bodyBytes.isEmpty) return const [];

    try {
      final wert = jsonDecode(utf8.decode(antwort.bodyBytes));
      if (wert is! List) return const [];

      return [
        for (final eintrag in wert)
          if (eintrag is Map<String, dynamic>) eintrag,
      ];
    } on FormatException {
      return const [];
    }
  }

  static Map<String, dynamic> _map(Object? wert) {
    return wert is Map<String, dynamic> ? wert : const {};
  }

  static String _text(Object? wert, String feld) {
    if (wert is String && wert.isNotEmpty) return wert;
    throw FormatException('Antwort enthält kein gültiges Feld "$feld"');
  }
}
