import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../core/database/database_provider.dart';
import '../core/stammdaten_lookup.dart';
import '../models/bericht.dart';
import '../services/api_client.dart';
import '../services/bericht_mapper.dart';
import '../services/bericht_service.dart';
import '../services/historie_mapper.dart';
import 'anlagenplan_provider.dart';
import 'auth_provider.dart';
import 'firmendaten_provider.dart';
import 'kunden_provider.dart';

final berichtServiceProvider = Provider<BerichtService>(
  (ref) => const BerichtService(),
);

final berichteProvider = AsyncNotifierProvider<BerichteNotifier, List<Bericht>>(
  BerichteNotifier.new,
);

/// Berichte werden serverseitig gespeichert und lokal zwischengespeichert.
///
/// Geladen wird die Liste vom Server (`GET /api/berichte`); bei Netzfehlern
/// greift der lokale Cache. Anlegen und Löschen laufen online über die API.
class BerichteNotifier extends AsyncNotifier<List<Bericht>> {
  AppDatabase get _db => ref.read(appDatabaseProvider);

  ApiClient get _api => ref.read(apiClientProvider);

  @override
  Future<List<Bericht>> build() async {
    final benutzer = ref.watch(aktuellerBenutzerProvider);

    if (benutzer == null) return const [];

    return _laden();
  }

  /// Lädt die Berichte vom Server und aktualisiert den lokalen Cache.
  Future<List<Bericht>> _laden() async {
    try {
      final json = await _api.getJsonListe('/api/berichte');
      final berichte = json.map(berichtAusApi).toList();
      await _cacheSchreiben(berichte);
      return berichte;
    } on ApiException catch (fehler) {
      // Nur echte Offline-/Netzfehler (Status 0) fallen auf den Cache zurück.
      if (fehler.statusCode != 0) rethrow;
      return _cacheLesen();
    }
  }

  Future<void> _cacheSchreiben(List<Bericht> berichte) {
    final eintraege = [
      for (final bericht in berichte)
        BerichteCompanion.insert(
          serverId: Value(bericht.id),
          kundeName: bericht.kundeName,
          bereichName: bericht.bereichName,
          zeitraumVon: Value(bericht.zeitraumVon),
          zeitraumBis: Value(bericht.zeitraumBis),
          erstelltAm: bericht.erstelltAm,
          daten: jsonEncode(bericht.toJson()),
        ),
    ];

    return _db.berichteCacheErsetzen(eintraege);
  }

  Future<List<Bericht>> _cacheLesen() async {
    final zeilen = await _db.berichteLaden();
    return [for (final zeile in zeilen) _ausZeile(zeile)];
  }

  Bericht _ausZeile(BerichtZeile zeile) {
    final daten = jsonDecode(zeile.daten);

    return Bericht.ausJson(
      id: zeile.serverId,
      kundeName: zeile.kundeName,
      bereichName: zeile.bereichName,
      zeitraumVon: zeile.zeitraumVon,
      zeitraumBis: zeile.zeitraumBis,
      erstelltAm: zeile.erstelltAm,
      daten: daten is Map<String, dynamic> ? daten : const {},
    );
  }

  Future<Object?> erstellen({
    required String kundenId,
    required String bereichId,
    DateTime? von,
    DateTime? bis,
    bool komponentenAnhaenge = true,
    bool komponentenEigenschaften = true,
  }) async {
    final vorher = state;

    try {
      final kunden = ref.read(kundenProvider).value ?? const [];
      final kunde = findeKunde(kunden, kundenId);

      if (kunde == null) {
        throw const ApiException(0, 'Kunde nicht gefunden');
      }

      final eintrag = findeBereich(kunden, bereichId);

      if (eintrag == null) {
        throw const ApiException(0, 'Bereich nicht gefunden');
      }

      final planDaten = await ref.read(anlagenplanProvider(bereichId).future);

      final historieAntwort = await _api.getJsonListe(
        '/api/wartungshistorie'
        '?kundenId=${Uri.encodeQueryComponent(kundenId)}&limit=500',
      );

      final historie = historieAntwort.map(historieAusApi).toList()
        ..sort((a, b) {
          final zeitA = a.ereignetAm;
          final zeitB = b.ereignetAm;

          if (zeitA == null) return 1;
          if (zeitB == null) return -1;

          return zeitB.compareTo(zeitA);
        });

      final vonNormalisiert = von == null
          ? null
          : DateTime(von.year, von.month, von.day);
      final bisNormalisiert = bis == null
          ? null
          : DateTime(bis.year, bis.month, bis.day, 23, 59, 59, 999);

      final bericht = ref
          .read(berichtServiceProvider)
          .erstelle(
            kunde: kunde,
            bereich: eintrag.bereich,
            plan: planDaten?.plan,
            planElemente: planDaten?.elemente ?? const [],
            historie: historie,
            zeitraumVon: vonNormalisiert,
            zeitraumBis: bisNormalisiert,
            komponentenAnhaenge: komponentenAnhaenge,
            komponentenEigenschaften: komponentenEigenschaften,
            firma: ref.read(firmendatenProvider).value,
          );

      await _api.postJson('/api/berichte', berichtZuApi(bericht));

      state = AsyncData(await _laden());
      return null;
    } catch (fehler) {
      state = vorher;
      return fehler;
    }
  }

  Future<Object?> loeschen(String id) async {
    final vorher = state;

    try {
      await _api.delete('/api/berichte/$id');
      state = AsyncData(await _laden());
      return null;
    } catch (fehler) {
      state = vorher;
      return fehler;
    }
  }
}
