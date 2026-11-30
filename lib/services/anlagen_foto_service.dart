import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../core/database/app_database.dart';

class AnlagenFotoException implements Exception {
  const AnlagenFotoException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Dauerhafte lokale Ablage für Anlagenfotos.
abstract class AnlagenFotoService {
  /// Lädt die gespeicherten Pfade, indiziert nach Anlagen-ID.
  Future<Map<String, String>> ladePfade();

  /// Kopiert das Quellbild in den App-Dokumentenspeicher und speichert den
  /// neuen Pfad. Ein bisheriges Foto derselben Anlage wird entfernt.
  Future<String> speichere(String anlagenId, String quellPfad);

  /// Speichert heruntergeladene Bilddaten lokal (Server-Foto-Cache).
  Future<String> speichereBytes(
    String anlagenId,
    List<int> bytes,
    String endung,
  );

  /// Entfernt den Metadateneintrag und die zugehörige Datei.
  Future<void> entferne(String anlagenId, String? pfad);
}

class LokalerAnlagenFotoService implements AnlagenFotoService {
  LokalerAnlagenFotoService(
    this._datenbank, {
    Future<Directory> Function()? dokumenteVerzeichnis,
  }) : _dokumenteVerzeichnis =
           dokumenteVerzeichnis ?? getApplicationDocumentsDirectory;

  final AppDatabase _datenbank;
  final Future<Directory> Function() _dokumenteVerzeichnis;

  static const _unterverzeichnis = 'anlagenfotos';
  static const _maxGroesseBytes = 25 * 1024 * 1024;
  static const _erlaubteEndungen = {
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
    '.heic',
    '.heif',
  };

  @override
  Future<Map<String, String>> ladePfade() => _datenbank.anlagenFotosLaden();

  @override
  Future<String> speichere(String anlagenId, String quellPfad) async {
    final quelle = File(quellPfad);

    if (!await quelle.exists()) {
      throw const AnlagenFotoException(
        'Die ausgewählte Bilddatei wurde nicht gefunden.',
      );
    }

    final groesse = await quelle.length();
    if (groesse > _maxGroesseBytes) {
      throw const AnlagenFotoException(
        'Das Bild ist zu groß. Maximal erlaubt sind 25 MB.',
      );
    }

    final endung = p.extension(quellPfad).toLowerCase();
    if (!_erlaubteEndungen.contains(endung)) {
      throw const AnlagenFotoException(
        'Dieses Bildformat wird nicht unterstützt.',
      );
    }

    final verzeichnis = await _fotoVerzeichnis();
    final zielPfad = p.join(
      verzeichnis.path,
      '$anlagenId-${const Uuid().v4()}$endung',
    );

    final ziel = await quelle.copy(zielPfad);
    final alterPfad = await _datenbank.anlagenFotoPfad(anlagenId);

    try {
      await _datenbank.anlagenFotoSpeichern(anlagenId, ziel.path);
    } catch (_) {
      await _dateiLoeschen(ziel.path);
      rethrow;
    }

    if (alterPfad != null && alterPfad != ziel.path) {
      await _dateiLoeschen(alterPfad);
    }

    return ziel.path;
  }

  @override
  Future<String> speichereBytes(
    String anlagenId,
    List<int> bytes,
    String endung,
  ) async {
    final normalisiert = endung.toLowerCase();
    final sichereEndung = _erlaubteEndungen.contains(normalisiert)
        ? normalisiert
        : '.jpg';

    final verzeichnis = await _fotoVerzeichnis();
    final zielPfad = p.join(
      verzeichnis.path,
      '$anlagenId-${const Uuid().v4()}$sichereEndung',
    );

    await File(zielPfad).writeAsBytes(bytes, flush: true);
    await _datenbank.anlagenFotoSpeichern(anlagenId, zielPfad);

    return zielPfad;
  }

  @override
  Future<void> entferne(String anlagenId, String? pfad) async {
    final gespeicherterPfad = await _datenbank.anlagenFotoPfad(anlagenId);

    await _datenbank.anlagenFotoLoeschen(anlagenId);
    await _dateiLoeschen(pfad ?? gespeicherterPfad);
  }

  Future<Directory> _fotoVerzeichnis() async {
    final dokumente = await _dokumenteVerzeichnis();
    final verzeichnis = Directory(p.join(dokumente.path, _unterverzeichnis));

    await verzeichnis.create(recursive: true);
    return verzeichnis;
  }

  Future<void> _dateiLoeschen(String? pfad) async {
    if (pfad == null) return;

    try {
      final verzeichnis = await _fotoVerzeichnis();

      // Nur Dateien innerhalb unseres eigenen Foto-Ordners löschen.
      if (!p.isWithin(verzeichnis.path, pfad)) return;

      final datei = File(pfad);
      if (await datei.exists()) {
        await datei.delete();
      }
    } on FileSystemException {
      // Aufräumen darf den eigentlichen Ablauf nicht blockieren.
    }
  }
}
