import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class KomponentenFotoException implements Exception {
  const KomponentenFotoException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Dauerhafte lokale Ablage für Komponenten-Fotoanhänge.
abstract class KomponentenFotoService {
  Future<String> speichere(String komponenteId, String quellPfad);

  /// Speichert bereits geladene Rohdaten (z. B. ein Server-Foto) dauerhaft.
  Future<String> speichereBytes(
    String komponenteId,
    List<int> bytes,
    String endung,
  );

  Future<void> entferne(String? pfad);
  String mimeTypFuer(String pfad);
}

class LokalerKomponentenFotoService implements KomponentenFotoService {
  LokalerKomponentenFotoService({
    Future<Directory> Function()? dokumenteVerzeichnis,
  }) : _dokumenteVerzeichnis =
           dokumenteVerzeichnis ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _dokumenteVerzeichnis;

  static const _unterverzeichnis = 'komponentenfotos';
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
  Future<String> speichere(String komponenteId, String quellPfad) async {
    final quelle = File(quellPfad);

    if (!await quelle.exists()) {
      throw const KomponentenFotoException(
        'Die ausgewählte Bilddatei wurde nicht gefunden.',
      );
    }

    final groesse = await quelle.length();
    if (groesse > _maxGroesseBytes) {
      throw const KomponentenFotoException(
        'Das Bild ist zu groß. Maximal erlaubt sind 25 MB.',
      );
    }

    final endung = p.extension(quellPfad).toLowerCase();
    if (!_erlaubteEndungen.contains(endung)) {
      throw const KomponentenFotoException(
        'Dieses Bildformat wird nicht unterstützt.',
      );
    }

    final verzeichnis = await _fotoVerzeichnis();
    final zielPfad = p.join(
      verzeichnis.path,
      '$komponenteId-${const Uuid().v4()}$endung',
    );

    final ziel = await quelle.copy(zielPfad);
    return ziel.path;
  }

  @override
  Future<String> speichereBytes(
    String komponenteId,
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
      '$komponenteId-${const Uuid().v4()}$sichereEndung',
    );

    await File(zielPfad).writeAsBytes(bytes, flush: true);
    return zielPfad;
  }

  @override
  Future<void> entferne(String? pfad) async {
    if (pfad == null) return;

    try {
      final verzeichnis = await _fotoVerzeichnis();

      if (!p.isWithin(verzeichnis.path, pfad)) return;

      final datei = File(pfad);
      if (await datei.exists()) {
        await datei.delete();
      }
    } on FileSystemException {
      // Aufräumen darf den eigentlichen Ablauf nicht blockieren.
    }
  }

  @override
  String mimeTypFuer(String pfad) {
    return switch (p.extension(pfad).toLowerCase()) {
      '.png' => 'image/png',
      '.webp' => 'image/webp',
      '.heic' || '.heif' => 'image/heic',
      _ => 'image/jpeg',
    };
  }

  Future<Directory> _fotoVerzeichnis() async {
    final dokumente = await _dokumenteVerzeichnis();
    final verzeichnis = Directory(p.join(dokumente.path, _unterverzeichnis));

    await verzeichnis.create(recursive: true);
    return verzeichnis;
  }
}
