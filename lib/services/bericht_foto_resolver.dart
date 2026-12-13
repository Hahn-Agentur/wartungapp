import 'dart:io';

import '../core/database/app_database.dart';
import '../models/bericht.dart';
import 'api_client.dart';
import 'komponenten_foto_service.dart';

/// Löst ein Berichtsfoto zu einer lokalen Datei auf.
///
/// Reihenfolge:
/// 1. gespeicherter Pfad aus dem Bericht (wenn die Datei existiert),
/// 2. lokale Datei über die stabilen IDs (`serverFotoId`/`clientFotoId`),
/// 3. autorisierter Download vom Server (mit lokalem Cache).
///
/// So bleibt ein Berichtsfoto auch nach einem Re-Download, Neustart oder auf
/// einem anderen Gerät anzeigbar.
class BerichtFotoResolver {
  BerichtFotoResolver(this._db, this._api, this._fotoService);

  final AppDatabase _db;
  final ApiClient _api;
  final KomponentenFotoService _fotoService;

  Future<File?> loese(BerichtFoto foto, {String komponenteId = ''}) async {
    // 1. Gespeicherter Pfad aus dem Bericht (meist aktuell).
    if (foto.pfad.isNotEmpty && File(foto.pfad).existsSync()) {
      return File(foto.pfad);
    }

    // 2. Lokale Datei über die stabilen IDs finden.
    final zeile = await _findeZeile(foto);
    if (zeile != null &&
        zeile.pfad.isNotEmpty &&
        File(zeile.pfad).existsSync()) {
      return File(zeile.pfad);
    }

    // 3. Vom Server laden und lokal cachen.
    final serverId = foto.serverFotoId;
    if (serverId == null) return null;

    final id = _komponentenId(zeile, komponenteId);

    try {
      final bytes = await _api.getBytes('/api/fotos/$serverId/datei');
      if (bytes.isEmpty) return null;

      final pfad = await _fotoService.speichereBytes(
        id,
        bytes,
        _endungFuerMimeTyp(foto.mimeTyp),
      );

      if (zeile != null) {
        await _db.komponentenFotoPfadSetzen(zeile.id, pfad);
      }

      return File(pfad);
    } catch (_) {
      return null;
    }
  }

  String _komponentenId(KomponentenFotoZeile? zeile, String fallback) {
    final ausZeile = zeile?.komponenteId;

    if (ausZeile != null && ausZeile.isNotEmpty) return ausZeile;
    if (fallback.isNotEmpty) return fallback;

    return 'berichtsfoto';
  }

  Future<KomponentenFotoZeile?> _findeZeile(BerichtFoto foto) async {
    final serverId = foto.serverFotoId;
    if (serverId != null) {
      final zeile = await _db.komponentenFotoNachServerId(serverId);
      if (zeile != null) return zeile;
    }

    final clientId = foto.clientFotoId;
    if (clientId != null) {
      return _db.komponentenFotoNachClientId(clientId);
    }

    return null;
  }

  String _endungFuerMimeTyp(String mimeTyp) {
    return switch (mimeTyp.toLowerCase()) {
      'image/png' => '.png',
      'image/webp' => '.webp',
      'image/heic' || 'image/heif' => '.heic',
      _ => '.jpg',
    };
  }
}
