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
import 'anlagen_foto_provider.dart';
import 'auth_provider.dart';
import 'komponenten_foto_provider.dart';

final kundenProvider = AsyncNotifierProvider<KundenNotifier, List<Kunde>>(
  KundenNotifier.new,
);

class KundenNotifier extends AsyncNotifier<List<Kunde>> {
  ApiClient get _api => ref.read(apiClientProvider);

  AnlagenFotoService get _fotoService => ref.read(anlagenFotoServiceProvider);

  KomponentenFotoService get _komponentenFotoService =>
      ref.read(komponentenFotoServiceProvider);

  AppDatabase get _db => ref.read(appDatabaseProvider);

  List<Kunde> get _kunden => state.value ?? const [];

  @override
  Future<List<Kunde>> build() async {
    final benutzer = ref.watch(aktuellerBenutzerProvider);

    if (benutzer == null) return const [];

    return _lade();
  }

  Future<List<Kunde>> _lade() async {
    final snapshot = await _api.snapshot();
    final kunden = kundenAusSnapshot(snapshot);
    final fotoPfade = await _fotoService.ladePfade();

    final bekannteKomponentenIds = <String>{
      for (final kunde in kunden)
        for (final bereich in kunde.bereiche)
          for (final anlage in bereich.anlagen)
            for (final komponente in anlage.komponenten)
              if (komponente.id != null) komponente.id!,
    };

    final komponentenFotos = await _synchronisiereFotos(
      snapshot['fotos'],
      bekannteKomponentenIds,
    );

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
                      fotoPfade,
                      fotosProKomponente,
                    ),
                ],
              ),
          ],
        ),
    ];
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
    final antwort = await _api.postJson('/api/kunden', kundeZuApi(kunde));
    final neuerKunde = kundeAusApi(antwort);
    state = AsyncData([..._kunden, neuerKunde]);
  }

  Future<void> kundeBearbeiten(String kundenId, Kunde kunde) async {
    final eintrag = _kundeMitId(kundenId);

    final antwort = await _api.patchJson(
      '/api/kunden/$kundenId',
      kundePatchZuApi(kunde.copyWith(revision: eintrag.kunde.revision)),
    );
    final aktualisiert = kundeAusApi(antwort);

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

    await _api.delete('/api/kunden/$kundenId');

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

    final antwort = await _api.postJson(
      '/api/bereiche',
      bereichZuApi(kundenId, bereich),
    );
    final neuerBereich = bereichAusApi(antwort);

    _ersetzeKunde(
      eintrag.index,
      eintrag.kunde.copyWith(
        bereiche: [...eintrag.kunde.bereiche, neuerBereich],
      ),
    );
  }

  Future<void> bereichBearbeiten(String bereichId, Bereich bereich) async {
    final eintrag = _bereichMitId(bereichId);

    final antwort = await _api.patchJson(
      '/api/bereiche/$bereichId',
      bereichPatchZuApi(bereich.copyWith(revision: eintrag.bereich.revision)),
    );
    final aktualisiert = bereichAusApi(antwort);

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

    await _api.delete('/api/bereiche/$bereichId');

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

    final antwort = await _api.postJson(
      '/api/anlagen',
      anlageZuApi(bereichId, anlage),
    );
    final neueAnlage = anlageAusApi(antwort);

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

    await _api.delete('/api/anlagen/$anlagenId');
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

    final antwort = await _api.patchJson(
      '/api/anlagen/$anlagenId',
      anlagePatchZuApi(anlage.copyWith(revision: eintrag.anlage.revision)),
    );
    final aktualisiert = anlageAusApi(antwort);

    // Komponenten und das lokale Foto sind nicht Teil der PATCH-Antwort.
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

    _ersetzeAnlage(
      eintrag.kundenIndex,
      eintrag.bereichIndex,
      eintrag.anlagenIndex,
      eintrag.anlage.copyWith(fotoPfad: neuerPfad),
    );
  }

  Future<void> anlageFotoEntfernen(String anlagenId) async {
    final eintrag = _anlageMitId(anlagenId);

    await _fotoService.entferne(anlagenId, eintrag.anlage.fotoPfad);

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

    final antwort = await _api.postJson(
      '/api/komponenten',
      komponenteZuApi(anlagenId, komponente),
    );
    final neueKomponente = komponenteAusApi(antwort);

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

    final antwort = await _api.patchJson(
      '/api/komponenten/$komponentenId',
      komponentePatchZuApi(
        komponente.copyWith(revision: eintrag.komponente.revision),
      ),
    );
    final server = komponenteAusApi(antwort);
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

    final antwort = await _api.postJson(
      '/api/komponenten/$komponentenId/status',
      statusWechselZuApi(neuerStatus, bemerkung, wartungId: wartungId),
    );
    final komponenteJson = antwort['komponente'];

    if (komponenteJson is! Map<String, dynamic>) {
      throw const ApiException(0, 'Statusantwort enthielt keine Komponente');
    }

    final server = komponenteAusApi(komponenteJson);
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

    await _api.delete('/api/komponenten/$komponentenId');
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
