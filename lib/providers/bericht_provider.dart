import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../core/database/database_provider.dart';
import '../core/stammdaten_lookup.dart';
import '../models/bericht.dart';
import '../services/api_client.dart';
import '../services/bericht_foto_resolver.dart';
import '../services/bericht_mapper.dart';
import '../services/bericht_service.dart';
import '../services/historie_mapper.dart';
import 'anlagenplan_provider.dart';
import 'auth_provider.dart';
import 'firmendaten_provider.dart';
import 'komponenten_foto_provider.dart';
import 'kunden_provider.dart';

final berichtServiceProvider = Provider<BerichtService>(
  (ref) => const BerichtService(),
);

/// Löst Berichtsfotos zu lokalen Dateien auf (ggf. mit Server-Nachladen).
final berichtFotoResolverProvider = Provider<BerichtFotoResolver>((ref) {
  return BerichtFotoResolver(
    ref.read(appDatabaseProvider),
    ref.read(apiClientProvider),
    ref.read(komponentenFotoServiceProvider),
  );
});

/// Filter für die Berichtssuche: Kunde (optional) und Erstellmonat.
class BerichtFilter {
  const BerichtFilter({this.kundeId, this.monat});

  final String? kundeId;

  /// Jahr und Monat des Erstellungsdatums (Tag wird ignoriert).
  final DateTime? monat;

  bool get istLeer => kundeId == null && monat == null;

  @override
  bool operator ==(Object other) {
    return other is BerichtFilter &&
        other.kundeId == kundeId &&
        other.monat == monat;
  }

  @override
  int get hashCode => Object.hash(kundeId, monat);
}

/// Berichts-Metadaten, gefiltert nach Kunde und Monat.
final berichteProvider =
    AsyncNotifierProvider.family<
      BerichteNotifier,
      List<Bericht>,
      BerichtFilter
    >(BerichteNotifier.new);

/// Vollständiger Bericht (inkl. `daten`) für eine ID.
final berichtDetailProvider = FutureProvider.family<Bericht, String>((
  ref,
  id,
) async {
  final json = await ref.read(apiClientProvider).getJson('/api/berichte/$id');
  return berichtAusApi(json);
});

/// Löscht einen Bericht und lädt alle Berichtslisten neu.
Future<Object?> berichtLoeschen(WidgetRef ref, String id) async {
  try {
    await ref.read(apiClientProvider).delete('/api/berichte/$id');
    ref.invalidate(berichteProvider);
    return null;
  } catch (fehler) {
    return fehler;
  }
}

/// Lädt die Berichtsliste vom Server (mit Filter) und cached die ungefilterte
/// Liste für den Offline-Fall.
class BerichteNotifier extends AsyncNotifier<List<Bericht>> {
  BerichteNotifier(this.filter);

  final BerichtFilter filter;

  AppDatabase get _db => ref.read(appDatabaseProvider);

  ApiClient get _api => ref.read(apiClientProvider);

  @override
  Future<List<Bericht>> build() async {
    final benutzer = ref.watch(aktuellerBenutzerProvider);

    if (benutzer == null) return const [];

    return _laden();
  }

  Future<List<Bericht>> _laden() async {
    try {
      final json = await _api.getJsonListe(_pfad());
      final berichte = json.map(berichtAusApi).toList();

      // Nur die ungefilterte Liste dient als Offline-Cache.
      if (filter.istLeer) await _cacheSchreiben(berichte);

      return berichte;
    } on ApiException catch (fehler) {
      // Nur echte Offline-/Netzfehler (Status 0) fallen auf den Cache zurück.
      if (fehler.statusCode != 0) rethrow;
      return _cacheLesen();
    }
  }

  String _pfad() {
    final monat = filter.monat;
    final von = monat == null ? null : DateTime(monat.year, monat.month, 1);
    final bis = monat == null ? null : DateTime(monat.year, monat.month + 1, 1);

    final params = <String>[
      if (filter.kundeId != null)
        'kundeId=${Uri.encodeQueryComponent(filter.kundeId!)}',
      if (von != null)
        'von=${Uri.encodeQueryComponent(von.toUtc().toIso8601String())}',
      if (bis != null)
        'bis=${Uri.encodeQueryComponent(bis.toUtc().toIso8601String())}',
    ];

    return params.isEmpty
        ? '/api/berichte'
        : '/api/berichte?${params.join('&')}';
  }

  Future<void> _cacheSchreiben(List<Bericht> berichte) {
    final eintraege = [
      for (final bericht in berichte)
        BerichteCompanion.insert(
          serverId: Value(bericht.id),
          kundeId: Value(bericht.kundeId),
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
    final alle = [for (final zeile in zeilen) _ausZeile(zeile)];
    return [
      for (final bericht in alle)
        if (_passt(bericht)) bericht,
    ];
  }

  bool _passt(Bericht bericht) {
    if (filter.kundeId != null && bericht.kundeId != filter.kundeId) {
      return false;
    }

    final monat = filter.monat;
    if (monat != null) {
      final zeit = bericht.erstelltAm.toLocal();
      if (zeit.year != monat.year || zeit.month != monat.month) return false;
    }

    return true;
  }

  Bericht _ausZeile(BerichtZeile zeile) {
    final daten = jsonDecode(zeile.daten);

    return Bericht.ausJson(
      id: zeile.serverId,
      kundeId: zeile.kundeId,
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

      ref.invalidate(berichteProvider);
      return null;
    } catch (fehler) {
      return fehler;
    }
  }
}
