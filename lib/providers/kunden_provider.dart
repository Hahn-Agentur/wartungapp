import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/database/app_database.dart';
import '../core/database/database_provider.dart';
import '../models/anlage.dart';
import '../models/anlagen_komponente.dart';
import '../models/bereich.dart';
import '../models/komponenten_foto.dart';
import '../models/komponenten_status.dart';
import '../models/kunde.dart';
import '../services/anlagen_foto_service.dart';
import '../services/api_client.dart';
import '../services/komponenten_foto_service.dart';
import '../services/master_data_mapper.dart';
import '../services/sync_delta.dart';
import '../services/sync_service.dart';
import 'anlagen_foto_provider.dart';
import 'auth_provider.dart';
import 'komponenten_foto_provider.dart';
import 'sync_service_provider.dart';

final kundenProvider = AsyncNotifierProvider<KundenNotifier, List<Kunde>>(
  KundenNotifier.new,
);

class KundenNotifier extends AsyncNotifier<List<Kunde>> {
  ApiClient get _api => ref.read(apiClientProvider);

  AnlagenFotoService get _fotoService => ref.read(anlagenFotoServiceProvider);

  KomponentenFotoService get _komponentenFotoService =>
      ref.read(komponentenFotoServiceProvider);

  AppDatabase get _db => ref.read(appDatabaseProvider);

  SyncService get _sync => ref.read(syncServiceProvider);

  /// Meldet abgelehnte Sync-Operationen als Fehler (z. B. fehlende Rechte).
  void _pruefe(SyncErgebnis ergebnis) {
    if (ergebnis.status == SyncStatus.rejected) {
      throw ApiException(0, ergebnis.message ?? 'Aktion abgelehnt');
    }
  }

  List<Kunde> get _kunden => state.value ?? const [];

  /// Läuft gerade ein Foto-Sync im Hintergrund?
  Future<void>? _fotoSync;

  /// Laufender Foto-Sync (für Tests, um darauf zu warten).
  Future<void>? get fotoSync => _fotoSync;

  @override
  Future<List<Kunde>> build() async {
    final benutzer = ref.watch(aktuellerBenutzerProvider);

    if (benutzer == null) return const [];

    // Ausstehende Änderungen best-effort nachsenden (Offline: bleibt gemerkt).
    try {
      await _sync.flushen();
    } catch (_) {
      // Fehler beim Flushen dürfen das Laden nicht verhindern.
    }

    return _lade();
  }

  Future<List<Kunde>> _lade() async {
    final snapshot = await _ladeDaten();
    final outbox = await _db.outboxLaden();
    final mitLokal = _wendeOutboxAn(snapshot, outbox);
    final kunden = kundenAusSnapshot(mitLokal);

    // Sofort mit den lokal vorhandenen Daten anzeigen (kein Netz-Foto-Sync).
    final schnell = _haengeFotosAn(
      kunden,
      await _fotoService.ladePfade(),
      await _db.komponentenFotosLaden(),
    );

    // Fehlende Fotos im Hintergrund nachladen und danach neu aufbauen.
    _starteFotoSync(mitLokal);

    return schnell;
  }

  /// Reicht die Foto-Syncs nach (Anlagen- und Komponentenfotos) und baut den
  /// aktuellen Baum mit den ergänzten Fotos neu auf.
  void _starteFotoSync(Map<String, dynamic> mitLokal) {
    if (_fotoSync != null) return;

    final future = _fotosNachreichen(mitLokal);
    _fotoSync = future;
    unawaited(future.whenComplete(() => _fotoSync = null));
  }

  Future<void> _fotosNachreichen(Map<String, dynamic> mitLokal) async {
    try {
      final kunden = kundenAusSnapshot(mitLokal);
      final fotoPfade = await _fotoService.ladePfade();
      final anlagenFotoPfade = await _synchronisiereAnlagenFotos(
        kunden,
        fotoPfade,
      );

      final bekannteKomponentenIds = <String>{
        for (final kunde in kunden)
          for (final bereich in kunde.bereiche)
            for (final anlage in bereich.anlagen)
              for (final komponente in anlage.komponenten)
                if (komponente.id != null) komponente.id!,
      };

      final komponentenFotos = await _synchronisiereFotos(
        mitLokal['fotos'],
        bekannteKomponentenIds,
      );

      if (!ref.mounted) return;

      state = AsyncData(
        _haengeFotosAn(_kunden, anlagenFotoPfade, komponentenFotos),
      );
    } catch (_) {
      // Foto-Sync ist best-effort; Fehler dürfen die Anzeige nicht stören.
    }
  }

  /// Hängt die angegebenen Fotos an den Baum (bzw. ersetzt sie).
  List<Kunde> _haengeFotosAn(
    List<Kunde> kunden,
    Map<String, String> anlagenFotoPfade,
    List<KomponentenFotoZeile> komponentenFotos,
  ) {
    final fotosProKomponente = <String, List<KomponentenFoto>>{};

    for (final zeile in komponentenFotos) {
      if (zeile.geloescht) continue;

      fotosProKomponente
          .putIfAbsent(zeile.komponenteId, () => [])
          .add(_fotoAusZeile(zeile));
    }

    return [
      for (final kunde in kunden)
        kunde.copyWith(
          bereiche: [
            for (final bereich in kunde.bereiche)
              bereich.copyWith(
                anlagen: [
                  for (final anlage in bereich.anlagen)
                    _anlageMitLokalenDaten(
                      anlage,
                      anlagenFotoPfade,
                      fotosProKomponente,
                    ),
                ],
              ),
          ],
        ),
    ];
  }

  /// Lädt den aktuellen Datenstand: bevorzugt als Delta seit dem letzten
  /// Cursor, sonst als vollständigen Snapshot. Offline kommt der Cache.
  Future<Map<String, dynamic>> _ladeDaten() async {
    final cursor = await _db.syncCursorLesen();
    final cache = await _db.syncSnapshotLesen();
    final zwischengespeichert = cache == null ? null : jsonDecode(cache);

    if (cursor != null && zwischengespeichert is Map<String, dynamic>) {
      try {
        return await _ladeDelta(zwischengespeichert, cursor);
      } on ApiException catch (fehler) {
        // Offline → Cache. Andere Fehler → Voll-Snapshot darunter.
        if (fehler.statusCode == 0) return zwischengespeichert;
      }
    }

    return _ladeVollstaendig();
  }

  /// Holt Änderungen seit [cursor] und pflegt den Cache inkrementell.
  Future<Map<String, dynamic>> _ladeDelta(
    Map<String, dynamic> basis,
    int cursor,
  ) async {
    var snapshot = basis;
    var aktuellerCursor = cursor;

    // Gegen Endlosschleifen bei fehlerhaften Servern abgesichert.
    for (var i = 0; i < 200; i++) {
      final antwort = await _api.syncChanges(since: aktuellerCursor);
      final changes = antwort['changes'];

      if (changes is List) {
        // Löschungen sind serverseitig nicht vollständig protokolliert
        // (Kaskaden) → sicherheitshalber komplett neu laden.
        if (enthaeltLoeschung(changes)) return _ladeVollstaendig();

        snapshot = wendeAenderungenAn(snapshot, changes);
      }

      final neuerCursor = antwort['nextCursor'];
      if (neuerCursor is int) aktuellerCursor = neuerCursor;

      if (antwort['hasMore'] != true) break;
    }

    snapshot = {...snapshot, 'cursor': aktuellerCursor};
    await _db.syncSnapshotSchreiben(jsonEncode(snapshot));
    await _db.syncCursorSchreiben(aktuellerCursor);
    return snapshot;
  }

  /// Lädt den vollständigen Snapshot und schreibt Cache und Cursor.
  Future<Map<String, dynamic>> _ladeVollstaendig() async {
    try {
      final snapshot = await _api.snapshot();
      await _db.syncSnapshotSchreiben(jsonEncode(snapshot));
      await _db.syncCursorSchreiben(_cursorAus(snapshot));
      return snapshot;
    } on ApiException catch (fehler) {
      // Nur echte Offline-/Netzfehler (Status 0) fallen auf den Cache zurück.
      if (fehler.statusCode != 0) rethrow;

      final cache = await _db.syncSnapshotLesen();
      final daten = cache == null ? null : jsonDecode(cache);

      if (daten is Map<String, dynamic>) return daten;

      rethrow;
    }
  }

  int _cursorAus(Map<String, dynamic> snapshot) {
    final cursor = snapshot['cursor'];
    return cursor is int ? cursor : 0;
  }

  Anlage _anlageMitLokalenDaten(
    Anlage anlage,
    Map<String, String> fotoPfade,
    Map<String, List<KomponentenFoto>> fotosProKomponente,
  ) {
    final id = anlage.id;
    final pfad = id == null ? null : fotoPfade[id];
    final mitFoto = pfad == null ? anlage : anlage.copyWith(fotoPfad: pfad);

    final komponenten = [
      for (final komponente in mitFoto.komponenten)
        komponente.copyWith(
          fotos: komponente.id == null
              ? const []
              : fotosProKomponente[komponente.id] ?? const [],
        ),
    ];

    return mitFoto.copyWith(komponenten: komponenten);
  }

  KomponentenFoto _fotoAusZeile(KomponentenFotoZeile zeile) {
    return KomponentenFoto(
      id: zeile.id,
      komponenteId: zeile.komponenteId,
      serverFotoId: zeile.serverFotoId,
      clientFotoId: zeile.clientFotoId,
      pfad: zeile.pfad,
      beschreibung: zeile.beschreibung,
      mimeTyp: zeile.mimeTyp,
      aufgenommenAm: zeile.aufgenommenAm,
    );
  }

  /// Führt lokale Fotos mit den Server-Fotos zusammen.
  ///
  /// - lädt fehlende Server-Fotos herunter und legt sie lokal an,
  /// - verknüpft vorhandene lokale Fotos mit ihrer Server-ID,
  /// - sendet noch ausstehende Uploads erneut (Offline-Nachzügler),
  /// - berücksichtigt lokale Löschungen (Tombstones), damit gelöschte
  ///   Server-Fotos nicht erneut auftauchen.
  Future<List<KomponentenFotoZeile>> _synchronisiereFotos(
    Object? serverFotosRoh,
    Set<String> bekannteKomponentenIds,
  ) async {
    final vorhandene = await _db.komponentenFotosLaden();

    final nachClientId = <String, KomponentenFotoZeile>{};
    final nachServerId = <String, KomponentenFotoZeile>{};
    final geloeschtClient = <String>{};
    final geloeschtServer = <String>{};

    for (final zeile in vorhandene) {
      final clientId = zeile.clientFotoId;
      final serverId = zeile.serverFotoId;

      if (zeile.geloescht) {
        if (clientId != null) geloeschtClient.add(clientId);
        if (serverId != null) geloeschtServer.add(serverId);
        continue;
      }

      if (clientId != null) nachClientId[clientId] = zeile;
      if (serverId != null) nachServerId[serverId] = zeile;
    }

    // Ausstehende Uploads (z. B. offline aufgenommen) erneut senden.
    for (final zeile in vorhandene) {
      final clientId = zeile.clientFotoId;

      if (zeile.geloescht ||
          zeile.serverFotoId != null ||
          clientId == null ||
          !bekannteKomponentenIds.contains(zeile.komponenteId)) {
        continue;
      }

      final serverId = await _fotoHochladen(
        zeile.komponenteId,
        zeile.pfad,
        clientId,
        zeile.aufgenommenAm,
        zeile.beschreibung,
      );

      if (serverId != null) {
        await _db.komponentenFotoServerIdSetzen(zeile.id, serverId);
      }
    }

    // Server-Fotos übernehmen, die lokal noch fehlen.
    for (final json in _maps(serverFotosRoh)) {
      final serverId = json['id'];
      final komponentenId = json['komponenteId'];

      if (serverId is! String ||
          komponentenId is! String ||
          !bekannteKomponentenIds.contains(komponentenId)) {
        continue;
      }

      final clientIdRoh = json['clientFotoId'];
      final clientId = clientIdRoh is String && clientIdRoh.isNotEmpty
          ? clientIdRoh
          : null;

      if (geloeschtServer.contains(serverId)) continue;
      if (clientId != null && geloeschtClient.contains(clientId)) continue;

      final vorhanden =
          nachServerId[serverId] ??
          (clientId == null ? null : nachClientId[clientId]);

      if (vorhanden != null) {
        if (vorhanden.serverFotoId == null) {
          await _db.komponentenFotoServerIdSetzen(vorhanden.id, serverId);
          nachServerId[serverId] = vorhanden;
        }

        final pfad = vorhanden.pfad;
        if (pfad.isEmpty || !File(pfad).existsSync()) {
          final neuerPfad = await _serverFotoHerunterladen(json, komponentenId);
          if (neuerPfad != null) {
            await _db.komponentenFotoPfadSetzen(vorhanden.id, neuerPfad);
          }
        }

        continue;
      }

      final neuerPfad = await _serverFotoHerunterladen(json, komponentenId);
      if (neuerPfad == null) continue;

      await _db.komponentenFotoSpeichern(
        KomponentenFotosCompanion.insert(
          komponenteId: komponentenId,
          serverFotoId: Value(serverId),
          clientFotoId: Value(clientId),
          pfad: neuerPfad,
          beschreibung: _textOder(json['beschreibung']),
          mimeTyp: _textOder(json['mimeTyp'], 'image/jpeg'),
          aufgenommenAm: _datumOder(json['aufgenommenAm']),
        ),
      );
    }

    return _db.komponentenFotosLaden();
  }

  Future<String?> _serverFotoHerunterladen(
    Map<String, dynamic> json,
    String komponentenId,
  ) async {
    final dateiUrl = json['dateiUrl'];
    if (dateiUrl is! String || dateiUrl.isEmpty) return null;

    try {
      final bytes = await _api.getBytes(dateiUrl);
      if (bytes.isEmpty) return null;

      return await _komponentenFotoService.speichereBytes(
        komponentenId,
        bytes,
        _endungFuerMimeTyp(_textOder(json['mimeTyp'], 'image/jpeg')),
      );
    } catch (_) {
      // Konnte nicht geladen werden; beim nächsten Laden erneut versuchen.
      return null;
    }
  }

  String _endungFuerMimeTyp(String mimeTyp) {
    return switch (mimeTyp.toLowerCase()) {
      'image/png' => '.png',
      'image/webp' => '.webp',
      'image/heic' || 'image/heif' => '.heic',
      _ => '.jpg',
    };
  }

  /// Lädt fehlende Anlagenfotos vom Server (Cache) und sendet lokal gesetzte,
  /// noch nicht hochgeladene Fotos nach.
  Future<Map<String, String>> _synchronisiereAnlagenFotos(
    List<Kunde> kunden,
    Map<String, String> pfade,
  ) async {
    final ergebnis = {...pfade};

    for (final kunde in kunden) {
      for (final bereich in kunde.bereiche) {
        for (final anlage in bereich.anlagen) {
          final id = anlage.id;
          if (id == null) continue;

          if (await _db.anlagenFotoIstPending(id)) {
            final lokalerPfad = ergebnis[id];

            if (lokalerPfad != null && File(lokalerPfad).existsSync()) {
              final key = await _anlageFotoHochladen(id, lokalerPfad);
              if (key != null) {
                await _db.anlagenFotoPendingSetzen(id, false);
              }
            }
            continue;
          }

          final serverKey = anlage.serverFotoPfad;

          if (serverKey == null) {
            // Lokal vorhandenes Foto, das (noch) nicht auf dem Server ist → hochladen.
            final lokalerPfad = ergebnis[id];
            if (lokalerPfad != null && File(lokalerPfad).existsSync()) {
              await _anlageFotoHochladen(id, lokalerPfad);
            }
            continue;
          }

          final lokalerPfad = ergebnis[id];
          if (lokalerPfad != null && File(lokalerPfad).existsSync()) continue;

          final neu = await _anlageFotoHerunterladen(id, serverKey);
          if (neu != null) ergebnis[id] = neu;
        }
      }
    }

    return ergebnis;
  }

  Future<String?> _anlageFotoHochladen(String anlagenId, String pfad) async {
    try {
      final antwort = await _api.postMultipart(
        '/api/anlagen/$anlagenId/foto',
        dateiFeld: 'foto',
        dateiPfad: pfad,
        felder: const {},
      );

      final wert = antwort['fotoPfad'];
      return wert is String && wert.isNotEmpty ? wert : null;
    } catch (_) {
      // Offline/Fehler: bleibt lokal und wird beim nächsten Laden erneut versucht.
      return null;
    }
  }

  Future<String?> _anlageFotoHerunterladen(
    String anlagenId,
    String serverKey,
  ) async {
    try {
      final bytes = await _api.getBytes('/api/anlagen/$anlagenId/foto/datei');
      if (bytes.isEmpty) return null;

      return await _fotoService.speichereBytes(
        anlagenId,
        bytes,
        _endungAusSchluessel(serverKey),
      );
    } catch (_) {
      return null;
    }
  }

  String _endungAusSchluessel(String schluessel) {
    final punkt = schluessel.lastIndexOf('.');
    return punkt >= 0 ? schluessel.substring(punkt) : '.jpg';
  }

  List<Map<String, dynamic>> _maps(Object? wert) {
    if (wert is! List) return const [];

    return [
      for (final eintrag in wert)
        if (eintrag is Map<String, dynamic>) eintrag,
    ];
  }

  String _textOder(Object? wert, [String fallback = '']) {
    if (wert is String && wert.isNotEmpty) return wert;
    return fallback;
  }

  DateTime _datumOder(Object? wert) {
    if (wert is DateTime) return wert;
    if (wert is String) {
      return DateTime.tryParse(wert)?.toLocal() ?? DateTime.now();
    }
    return DateTime.now();
  }

  /// Lädt die Stammdaten neu, ohne die bisherigen Daten auszublenden.
  ///
  /// Bei einem Fehler bleiben die bisherigen Daten erhalten und der Fehler
  /// wird an den Aufrufer zurückgegeben, z. B. für eine SnackBar.
  Future<Object?> aktualisieren() async {
    final vorher = state;

    try {
      try {
        await _sync.flushen();
      } catch (_) {
        // Offline/Fehler: ausstehende Änderungen bleiben gemerkt.
      }

      state = AsyncData(await _lade());
      return null;
    } catch (fehler) {
      state = vorher;
      return fehler;
    }
  }

  // ----------------------------------------------------------
  // KUNDEN
  // ----------------------------------------------------------

  Future<void> kundeHinzufuegen(Kunde kunde) async {
    final id = const Uuid().v4();
    final payload = kundeZuApi(kunde);

    final ergebnis = await _sync.ausfuehren(
      entity: 'kunde',
      operation: 'create',
      entityId: id,
      payload: payload,
    );
    _pruefe(ergebnis);

    final neuerKunde = kundeAusApi(
      ergebnis.serverPayload ?? {'id': id, ...payload},
    );
    state = AsyncData([..._kunden, neuerKunde]);
  }

  Future<void> kundeBearbeiten(String kundenId, Kunde kunde) async {
    final eintrag = _kundeMitId(kundenId);
    final payload = kundePatchZuApi(
      kunde.copyWith(revision: eintrag.kunde.revision),
    );

    final ergebnis = await _sync.ausfuehren(
      entity: 'kunde',
      operation: 'update',
      entityId: kundenId,
      baseRevision: eintrag.kunde.revision,
      payload: payload,
    );
    _pruefe(ergebnis);

    final aktualisiert = kundeAusApi(
      ergebnis.serverPayload ?? {'id': kundenId, ...payload},
    );

    _ersetzeKunde(
      eintrag.index,
      aktualisiert.copyWith(
        id: aktualisiert.id ?? eintrag.kunde.id,
        bereiche: eintrag.kunde.bereiche,
      ),
    );
  }

  /// Löscht einen Kunden samt Bereichen, Anlagen und Komponenten.
  Future<void> kundeLoeschen(String kundenId) async {
    final eintrag = _kundeMitId(kundenId);

    final anlagenFotos = [
      for (final bereich in eintrag.kunde.bereiche)
        for (final anlage in bereich.anlagen)
          (id: anlage.id, pfad: anlage.fotoPfad),
    ];

    final komponentenIds = [
      for (final bereich in eintrag.kunde.bereiche)
        for (final anlage in bereich.anlagen)
          for (final komponente in anlage.komponenten) komponente.id,
    ];

    final loeschErgebnis = await _sync.ausfuehren(
      entity: 'kunde',
      operation: 'delete',
      entityId: kundenId,
    );
    _pruefe(loeschErgebnis);

    for (final foto in anlagenFotos) {
      await _entferneFotoQuietly(foto.id, foto.pfad);
    }

    await _entferneFotosFuerKomponenten(komponentenIds);

    final kunden = [..._kunden]..removeAt(eintrag.index);
    state = AsyncData(kunden);
  }

  // ----------------------------------------------------------
  // BEREICHE
  // ----------------------------------------------------------

  Future<void> bereichHinzufuegen(String kundenId, Bereich bereich) async {
    final eintrag = _kundeMitId(kundenId);
    final id = const Uuid().v4();
    final payload = bereichZuApi(kundenId, bereich);

    final ergebnis = await _sync.ausfuehren(
      entity: 'bereich',
      operation: 'create',
      entityId: id,
      payload: payload,
    );
    _pruefe(ergebnis);

    final neuerBereich = bereichAusApi(
      ergebnis.serverPayload ?? {'id': id, ...payload},
    );

    _ersetzeKunde(
      eintrag.index,
      eintrag.kunde.copyWith(
        bereiche: [...eintrag.kunde.bereiche, neuerBereich],
      ),
    );
  }

  Future<void> bereichBearbeiten(String bereichId, Bereich bereich) async {
    final eintrag = _bereichMitId(bereichId);
    final payload = bereichPatchZuApi(
      bereich.copyWith(revision: eintrag.bereich.revision),
    );

    final ergebnis = await _sync.ausfuehren(
      entity: 'bereich',
      operation: 'update',
      entityId: bereichId,
      baseRevision: eintrag.bereich.revision,
      payload: payload,
    );
    _pruefe(ergebnis);

    final aktualisiert = bereichAusApi(
      ergebnis.serverPayload ?? {'id': bereichId, ...payload},
    );

    _ersetzeBereich(
      eintrag.kundenIndex,
      eintrag.bereichIndex,
      aktualisiert.copyWith(
        id: aktualisiert.id ?? eintrag.bereich.id,
        kundenId: aktualisiert.kundenId ?? eintrag.bereich.kundenId,
        anlagen: eintrag.bereich.anlagen,
      ),
    );
  }

  Future<void> bereichLoeschen(String kundenId, String bereichId) async {
    final eintrag = _kundeMitId(kundenId);
    final bereichIndex = eintrag.kunde.bereiche.indexWhere(
      (bereich) => bereich.id == bereichId,
    );

    if (bereichIndex < 0) {
      throw const ApiException(0, 'Bereich nicht gefunden');
    }

    final anlagenFotos = [
      for (final anlage in eintrag.kunde.bereiche[bereichIndex].anlagen)
        (id: anlage.id, pfad: anlage.fotoPfad),
    ];

    final komponentenIds = [
      for (final anlage in eintrag.kunde.bereiche[bereichIndex].anlagen)
        for (final komponente in anlage.komponenten) komponente.id,
    ];

    final loeschErgebnis = await _sync.ausfuehren(
      entity: 'bereich',
      operation: 'delete',
      entityId: bereichId,
    );
    _pruefe(loeschErgebnis);

    for (final foto in anlagenFotos) {
      await _entferneFotoQuietly(foto.id, foto.pfad);
    }

    await _entferneFotosFuerKomponenten(komponentenIds);

    final bereiche = [...eintrag.kunde.bereiche]..removeAt(bereichIndex);
    _ersetzeKunde(eintrag.index, eintrag.kunde.copyWith(bereiche: bereiche));
  }

  // ----------------------------------------------------------
  // ANLAGEN
  // ----------------------------------------------------------

  Future<Anlage> anlageHinzufuegen(String bereichId, Anlage anlage) async {
    final eintrag = _bereichMitId(bereichId);
    final id = const Uuid().v4();
    final payload = anlageZuApi(bereichId, anlage);

    final ergebnis = await _sync.ausfuehren(
      entity: 'anlage',
      operation: 'create',
      entityId: id,
      payload: payload,
    );
    _pruefe(ergebnis);

    final neueAnlage = anlageAusApi(
      ergebnis.serverPayload ?? {'id': id, ...payload},
    );

    _ersetzeBereich(
      eintrag.kundenIndex,
      eintrag.bereichIndex,
      eintrag.bereich.copyWith(
        anlagen: [...eintrag.bereich.anlagen, neueAnlage],
      ),
    );

    return neueAnlage;
  }

  Future<void> anlageLoeschen(String anlagenId) async {
    final eintrag = _anlageMitId(anlagenId);

    final ergebnis = await _sync.ausfuehren(
      entity: 'anlage',
      operation: 'delete',
      entityId: anlagenId,
    );
    _pruefe(ergebnis);

    await _entferneFotoQuietly(anlagenId, eintrag.anlage.fotoPfad);
    await _entferneFotosFuerKomponenten([
      for (final komponente in eintrag.anlage.komponenten) komponente.id,
    ]);

    final anlagen = [...eintrag.bereich.anlagen]
      ..removeAt(eintrag.anlagenIndex);

    _ersetzeBereich(
      eintrag.kundenIndex,
      eintrag.bereichIndex,
      eintrag.bereich.copyWith(anlagen: anlagen),
    );
  }

  Future<void> anlageBearbeiten(String anlagenId, Anlage anlage) async {
    final eintrag = _anlageMitId(anlagenId);
    final payload = anlagePatchZuApi(
      anlage.copyWith(revision: eintrag.anlage.revision),
    );

    final ergebnis = await _sync.ausfuehren(
      entity: 'anlage',
      operation: 'update',
      entityId: anlagenId,
      baseRevision: eintrag.anlage.revision,
      payload: payload,
    );
    _pruefe(ergebnis);

    final aktualisiert = anlageAusApi(
      ergebnis.serverPayload ?? {'id': anlagenId, ...payload},
    );

    // Komponenten und das lokale Foto sind nicht Teil der Antwort.
    final zusammengefuehrt = aktualisiert.copyWith(
      id: aktualisiert.id ?? eintrag.anlage.id,
      bereicheId: aktualisiert.bereicheId ?? eintrag.anlage.bereicheId,
      fotoPfad: eintrag.anlage.fotoPfad,
      komponenten: eintrag.anlage.komponenten,
    );

    _ersetzeAnlage(
      eintrag.kundenIndex,
      eintrag.bereichIndex,
      eintrag.anlagenIndex,
      zusammengefuehrt,
    );
  }

  Future<void> anlageFotoUebernehmen(String anlagenId, String quellPfad) async {
    final eintrag = _anlageMitId(anlagenId);
    final neuerPfad = await _fotoService.speichere(anlagenId, quellPfad);

    final serverKey = await _anlageFotoHochladen(anlagenId, neuerPfad);
    await _db.anlagenFotoPendingSetzen(anlagenId, serverKey == null);

    _ersetzeAnlage(
      eintrag.kundenIndex,
      eintrag.bereichIndex,
      eintrag.anlagenIndex,
      eintrag.anlage.copyWith(
        fotoPfad: neuerPfad,
        serverFotoPfad: serverKey ?? eintrag.anlage.serverFotoPfad,
      ),
    );
  }

  Future<void> anlageFotoEntfernen(String anlagenId) async {
    final eintrag = _anlageMitId(anlagenId);

    await _fotoService.entferne(anlagenId, eintrag.anlage.fotoPfad);
    await _db.anlagenFotoPendingSetzen(anlagenId, false);

    try {
      await _api.delete('/api/anlagen/$anlagenId/foto');
    } catch (_) {
      // Offline: Serverfoto bleibt vorerst erhalten.
    }

    _ersetzeAnlage(
      eintrag.kundenIndex,
      eintrag.bereichIndex,
      eintrag.anlagenIndex,
      eintrag.anlage.ohneFoto(),
    );
  }

  // ----------------------------------------------------------
  // KOMPONENTEN
  // ----------------------------------------------------------

  Future<AnlagenKomponente> komponenteHinzufuegen(
    String anlagenId,
    AnlagenKomponente komponente,
  ) async {
    final eintrag = _anlageMitId(anlagenId);
    final id = const Uuid().v4();
    final payload = komponenteZuApi(anlagenId, komponente);

    final ergebnis = await _sync.ausfuehren(
      entity: 'komponente',
      operation: 'create',
      entityId: id,
      payload: payload,
    );
    _pruefe(ergebnis);

    final neueKomponente = komponenteAusApi(
      ergebnis.serverPayload ?? {'id': id, ...payload},
    );

    _ersetzeAnlage(
      eintrag.kundenIndex,
      eintrag.bereichIndex,
      eintrag.anlagenIndex,
      eintrag.anlage.copyWith(
        komponenten: [...eintrag.anlage.komponenten, neueKomponente],
      ),
    );

    return neueKomponente;
  }

  Future<void> komponenteBearbeiten(
    String komponentenId,
    AnlagenKomponente komponente,
  ) async {
    final eintrag = _komponenteMitId(komponentenId);
    final payload = komponentePatchZuApi(
      komponente.copyWith(revision: eintrag.komponente.revision),
    );

    final ergebnis = await _sync.ausfuehren(
      entity: 'komponente',
      operation: 'update',
      entityId: komponentenId,
      baseRevision: eintrag.komponente.revision,
      payload: payload,
    );
    _pruefe(ergebnis);

    final server = komponenteAusApi(
      ergebnis.serverPayload ??
          {'id': komponentenId, 'anlagenId': eintrag.anlage.id, ...payload},
    );
    final aktualisiert = server.copyWith(
      erstelltVon: server.erstelltVon ?? eintrag.komponente.erstelltVon,
      fotos: eintrag.komponente.fotos,
    );
    final komponenten = [...eintrag.anlage.komponenten]
      ..[eintrag.komponentenIndex] = aktualisiert;

    _ersetzeAnlage(
      eintrag.kundenIndex,
      eintrag.bereichIndex,
      eintrag.anlagenIndex,
      eintrag.anlage.copyWith(komponenten: komponenten),
    );
  }

  Future<void> komponenteStatusAendern(
    String komponentenId,
    KomponentenStatus neuerStatus,
    String bemerkung, {
    String? wartungId,
  }) async {
    final eintrag = _komponenteMitId(komponentenId);

    final ergebnis = await _sync.ausfuehren(
      entity: 'status',
      operation: 'update',
      entityId: komponentenId,
      payload: statusWechselZuApi(neuerStatus, bemerkung, wartungId: wartungId),
    );
    _pruefe(ergebnis);

    final komponenteJson = ergebnis.serverPayload?['komponente'];

    final server = komponenteJson is Map<String, dynamic>
        ? komponenteAusApi(komponenteJson)
        : eintrag.komponente.copyWith(
            status: neuerStatus,
            revision: eintrag.komponente.revision + 1,
          );

    final aktualisiert = server.copyWith(
      erstelltVon: server.erstelltVon ?? eintrag.komponente.erstelltVon,
      fotos: eintrag.komponente.fotos,
    );
    final komponenten = [...eintrag.anlage.komponenten]
      ..[eintrag.komponentenIndex] = aktualisiert;

    _ersetzeAnlage(
      eintrag.kundenIndex,
      eintrag.bereichIndex,
      eintrag.anlagenIndex,
      eintrag.anlage.copyWith(komponenten: komponenten),
    );
  }

  Future<void> fotoHinzufuegen(
    String komponentenId,
    String quellPfad,
    String beschreibung,
  ) async {
    final eintrag = _komponenteMitId(komponentenId);
    final pfad = await _komponentenFotoService.speichere(
      komponentenId,
      quellPfad,
    );
    final mimeTyp = _komponentenFotoService.mimeTypFuer(pfad);
    final aufgenommenAm = DateTime.now();
    final clientFotoId = const Uuid().v4();

    final id = await _db.komponentenFotoSpeichern(
      KomponentenFotosCompanion.insert(
        komponenteId: komponentenId,
        pfad: pfad,
        beschreibung: beschreibung,
        mimeTyp: mimeTyp,
        aufgenommenAm: aufgenommenAm,
        clientFotoId: Value(clientFotoId),
      ),
    );

    var foto = KomponentenFoto(
      id: id,
      komponenteId: komponentenId,
      clientFotoId: clientFotoId,
      pfad: pfad,
      beschreibung: beschreibung,
      mimeTyp: mimeTyp,
      aufgenommenAm: aufgenommenAm,
    );

    final serverFotoId = await _fotoHochladen(
      komponentenId,
      pfad,
      clientFotoId,
      aufgenommenAm,
      beschreibung,
    );

    if (serverFotoId != null) {
      await _db.komponentenFotoServerIdSetzen(id, serverFotoId);
      foto = foto.copyWith(serverFotoId: serverFotoId);
    }

    final komponenten = [...eintrag.anlage.komponenten]
      ..[eintrag.komponentenIndex] = eintrag.komponente.copyWith(
        fotos: [...eintrag.komponente.fotos, foto],
      );

    _ersetzeAnlage(
      eintrag.kundenIndex,
      eintrag.bereichIndex,
      eintrag.anlagenIndex,
      eintrag.anlage.copyWith(komponenten: komponenten),
    );
  }

  Future<String?> _fotoHochladen(
    String komponentenId,
    String pfad,
    String clientFotoId,
    DateTime aufgenommenAm,
    String beschreibung,
  ) async {
    try {
      final antwort = await _api.postMultipart(
        '/api/fotos',
        dateiFeld: 'foto',
        dateiPfad: pfad,
        felder: {
          'komponenteId': komponentenId,
          'clientFotoId': clientFotoId,
          'aufgenommenAm': aufgenommenAm.toIso8601String(),
          'beschreibung': beschreibung,
        },
      );

      final id = antwort['id'];

      return id is String ? id : null;
    } catch (_) {
      // Foto bleibt lokal und kann später erneut hochgeladen werden.
      return null;
    }
  }

  Future<void> fotoBeschreibungAendern(int fotoId, String beschreibung) async {
    final treffer = _fotoMitId(fotoId);
    if (treffer == null) return;

    await _db.komponentenFotoAktualisieren(fotoId, beschreibung: beschreibung);

    final komponenten = [...treffer.anlage.komponenten]
      ..[treffer.komponentenIndex] = treffer.komponente.copyWith(
        fotos: [
          for (final foto in treffer.komponente.fotos)
            if (foto.id == fotoId)
              foto.copyWith(beschreibung: beschreibung)
            else
              foto,
        ],
      );

    _ersetzeAnlage(
      treffer.kundenIndex,
      treffer.bereichIndex,
      treffer.anlagenIndex,
      treffer.anlage.copyWith(komponenten: komponenten),
    );
  }

  Future<void> fotoLoeschen(int fotoId) async {
    final treffer = _fotoMitId(fotoId);
    if (treffer == null) return;

    await _db.komponentenFotoAlsGeloeschtMarkieren(fotoId);
    await _komponentenFotoService.entferne(treffer.foto.pfad);

    final komponenten = [...treffer.anlage.komponenten]
      ..[treffer.komponentenIndex] = treffer.komponente.copyWith(
        fotos: [
          for (final foto in treffer.komponente.fotos)
            if (foto.id != fotoId) foto,
        ],
      );

    _ersetzeAnlage(
      treffer.kundenIndex,
      treffer.bereichIndex,
      treffer.anlagenIndex,
      treffer.anlage.copyWith(komponenten: komponenten),
    );
  }

  Future<void> komponenteLoeschen(String komponentenId) async {
    final eintrag = _komponenteMitId(komponentenId);

    final ergebnis = await _sync.ausfuehren(
      entity: 'komponente',
      operation: 'delete',
      entityId: komponentenId,
    );
    _pruefe(ergebnis);

    await _entferneFotosFuerKomponenten([komponentenId]);

    final komponenten = [...eintrag.anlage.komponenten]
      ..removeAt(eintrag.komponentenIndex);

    _ersetzeAnlage(
      eintrag.kundenIndex,
      eintrag.bereichIndex,
      eintrag.anlagenIndex,
      eintrag.anlage.copyWith(komponenten: komponenten),
    );
  }

  // ----------------------------------------------------------
  // INTERNE HILFSMETHODEN (ID-Lookups)
  // ----------------------------------------------------------

  Future<void> _entferneFotoQuietly(String? anlagenId, String? pfad) async {
    if (anlagenId == null) return;

    try {
      await _fotoService.entferne(anlagenId, pfad);
    } catch (_) {
      // Das Aufräumen lokaler Dateien darf das Löschen nicht blockieren.
    }
  }

  Future<void> _entferneFotosFuerKomponenten(
    Iterable<String?> komponentenIds,
  ) async {
    for (final komponentenId in komponentenIds) {
      if (komponentenId == null) continue;

      try {
        final fotos = await _db.komponentenFotosFuerKomponente(komponentenId);

        for (final foto in fotos) {
          await _komponentenFotoService.entferne(foto.pfad);
        }

        await _db.komponentenFotosFuerKomponenteLoeschen(komponentenId);
      } catch (_) {
        // Aufräumen darf den eigentlichen Ablauf nicht blockieren.
      }
    }
  }

  ({
    int kundenIndex,
    int bereichIndex,
    int anlagenIndex,
    int komponentenIndex,
    Anlage anlage,
    AnlagenKomponente komponente,
    KomponentenFoto foto,
  })?
  _fotoMitId(int fotoId) {
    for (var kundenIndex = 0; kundenIndex < _kunden.length; kundenIndex++) {
      final bereiche = _kunden[kundenIndex].bereiche;

      for (
        var bereichIndex = 0;
        bereichIndex < bereiche.length;
        bereichIndex++
      ) {
        final anlagen = bereiche[bereichIndex].anlagen;

        for (
          var anlagenIndex = 0;
          anlagenIndex < anlagen.length;
          anlagenIndex++
        ) {
          final anlage = anlagen[anlagenIndex];

          for (
            var komponentenIndex = 0;
            komponentenIndex < anlage.komponenten.length;
            komponentenIndex++
          ) {
            final komponente = anlage.komponenten[komponentenIndex];

            for (final foto in komponente.fotos) {
              if (foto.id == fotoId) {
                return (
                  kundenIndex: kundenIndex,
                  bereichIndex: bereichIndex,
                  anlagenIndex: anlagenIndex,
                  komponentenIndex: komponentenIndex,
                  anlage: anlage,
                  komponente: komponente,
                  foto: foto,
                );
              }
            }
          }
        }
      }
    }

    return null;
  }

  ({int index, Kunde kunde}) _kundeMitId(String id) {
    final index = _kunden.indexWhere((kunde) => kunde.id == id);

    if (index < 0) {
      throw const ApiException(0, 'Kunde nicht gefunden');
    }

    return (index: index, kunde: _kunden[index]);
  }

  ({int kundenIndex, int bereichIndex, Bereich bereich}) _bereichMitId(
    String id,
  ) {
    for (var kundenIndex = 0; kundenIndex < _kunden.length; kundenIndex++) {
      final bereiche = _kunden[kundenIndex].bereiche;

      for (
        var bereichIndex = 0;
        bereichIndex < bereiche.length;
        bereichIndex++
      ) {
        final bereich = bereiche[bereichIndex];
        if (bereich.id == id) {
          return (
            kundenIndex: kundenIndex,
            bereichIndex: bereichIndex,
            bereich: bereich,
          );
        }
      }
    }

    throw const ApiException(0, 'Bereich nicht gefunden');
  }

  ({
    int kundenIndex,
    int bereichIndex,
    int anlagenIndex,
    Bereich bereich,
    Anlage anlage,
  })
  _anlageMitId(String id) {
    for (var kundenIndex = 0; kundenIndex < _kunden.length; kundenIndex++) {
      final bereiche = _kunden[kundenIndex].bereiche;

      for (
        var bereichIndex = 0;
        bereichIndex < bereiche.length;
        bereichIndex++
      ) {
        final bereich = bereiche[bereichIndex];
        final anlagen = bereich.anlagen;

        for (
          var anlagenIndex = 0;
          anlagenIndex < anlagen.length;
          anlagenIndex++
        ) {
          final anlage = anlagen[anlagenIndex];
          if (anlage.id == id) {
            return (
              kundenIndex: kundenIndex,
              bereichIndex: bereichIndex,
              anlagenIndex: anlagenIndex,
              bereich: bereich,
              anlage: anlage,
            );
          }
        }
      }
    }

    throw const ApiException(0, 'Anlage nicht gefunden');
  }

  ({
    int kundenIndex,
    int bereichIndex,
    int anlagenIndex,
    int komponentenIndex,
    Anlage anlage,
    AnlagenKomponente komponente,
  })
  _komponenteMitId(String id) {
    for (var kundenIndex = 0; kundenIndex < _kunden.length; kundenIndex++) {
      final bereiche = _kunden[kundenIndex].bereiche;

      for (
        var bereichIndex = 0;
        bereichIndex < bereiche.length;
        bereichIndex++
      ) {
        final anlagen = bereiche[bereichIndex].anlagen;

        for (
          var anlagenIndex = 0;
          anlagenIndex < anlagen.length;
          anlagenIndex++
        ) {
          final anlage = anlagen[anlagenIndex];
          final komponenten = anlage.komponenten;

          for (
            var komponentenIndex = 0;
            komponentenIndex < komponenten.length;
            komponentenIndex++
          ) {
            final komponente = komponenten[komponentenIndex];
            if (komponente.id == id) {
              return (
                kundenIndex: kundenIndex,
                bereichIndex: bereichIndex,
                anlagenIndex: anlagenIndex,
                komponentenIndex: komponentenIndex,
                anlage: anlage,
                komponente: komponente,
              );
            }
          }
        }
      }
    }

    throw const ApiException(0, 'Komponente nicht gefunden');
  }

  // ----------------------------------------------------------
  // INTERNE HILFSMETHODEN (immutable Updates)
  // ----------------------------------------------------------

  void _ersetzeKunde(int kundenIndex, Kunde kunde) {
    state = AsyncData([..._kunden]..[kundenIndex] = kunde);
  }

  void _ersetzeBereich(int kundenIndex, int bereichIndex, Bereich bereich) {
    final kunde = _kunden[kundenIndex];
    final bereiche = [...kunde.bereiche]..[bereichIndex] = bereich;
    _ersetzeKunde(kundenIndex, kunde.copyWith(bereiche: bereiche));
  }

  void _ersetzeAnlage(
    int kundenIndex,
    int bereichIndex,
    int anlagenIndex,
    Anlage anlage,
  ) {
    final bereich = _kunden[kundenIndex].bereiche[bereichIndex];
    final anlagen = [...bereich.anlagen]..[anlagenIndex] = anlage;
    _ersetzeBereich(
      kundenIndex,
      bereichIndex,
      bereich.copyWith(anlagen: anlagen),
    );
  }
}

/// Wendet noch nicht synchronisierte (offline gemerkte) Operationen auf einen
/// Snapshot an, damit die Anzeige konsistent zu den ausstehenden Änderungen ist.
Map<String, dynamic> _wendeOutboxAn(
  Map<String, dynamic> snapshot,
  List<OutboxEntry> eintraege,
) {
  if (eintraege.isEmpty) return snapshot;

  final daten = <String, dynamic>{...snapshot};
  final kunden = _kopiereListe(daten['kunden']);
  final bereiche = _kopiereListe(daten['bereiche']);
  final anlagen = _kopiereListe(daten['anlagen']);
  final komponenten = _kopiereListe(daten['komponenten']);

  daten['kunden'] = kunden;
  daten['bereiche'] = bereiche;
  daten['anlagen'] = anlagen;
  daten['komponenten'] = komponenten;

  const schluessel = {
    'kunde': 'kunden',
    'bereich': 'bereiche',
    'anlage': 'anlagen',
    'komponente': 'komponenten',
  };

  for (final op in eintraege) {
    final payload = _jsonMap(op.payload);
    final entityId = op.entityId.isEmpty ? null : op.entityId;

    if (op.entity == 'status') {
      if (entityId == null) continue;

      for (final komponente in komponenten) {
        if (komponente['id'] == entityId) {
          komponente['status'] = payload['neuerStatus'];
          komponente['revision'] =
              ((komponente['revision'] as num?)?.toInt() ?? 1) + 1;
        }
      }
      continue;
    }

    final key = schluessel[op.entity];
    if (key == null) continue;

    final liste = switch (key) {
      'kunden' => kunden,
      'bereiche' => bereiche,
      'anlagen' => anlagen,
      _ => komponenten,
    };

    switch (op.operation) {
      case 'create':
        liste.add({'id': entityId, 'revision': 1, ...payload});
      case 'update':
        for (final eintrag in liste) {
          if (eintrag['id'] == entityId) {
            eintrag
              ..addAll(payload)
              ..['revision'] =
                  ((eintrag['revision'] as num?)?.toInt() ?? 1) + 1;
          }
        }
      case 'delete':
        liste.removeWhere((eintrag) => eintrag['id'] == entityId);
    }
  }

  return daten;
}

List<Map<String, dynamic>> _kopiereListe(Object? roh) {
  if (roh is! List) return [];

  return [
    for (final eintrag in roh)
      if (eintrag is Map<String, dynamic>) {...eintrag},
  ];
}

Map<String, dynamic> _jsonMap(String wert) {
  final daten = jsonDecode(wert);
  return daten is Map<String, dynamic> ? daten : const {};
}
