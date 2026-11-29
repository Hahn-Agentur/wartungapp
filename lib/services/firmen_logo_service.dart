import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Dauerhafte lokale Ablage für das Firmenlogo.
abstract class FirmenLogoService {
  Future<String> speichere(String quellPfad);
  Future<void> entferne(String? pfad);
}

class LokalerFirmenLogoService implements FirmenLogoService {
  LokalerFirmenLogoService({Future<Directory> Function()? dokumenteVerzeichnis})
    : _dokumenteVerzeichnis =
          dokumenteVerzeichnis ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _dokumenteVerzeichnis;

  static const _unterverzeichnis = 'firmenlogo';
  static const _erlaubteEndungen = {
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
    '.heic',
    '.heif',
  };

  @override
  Future<String> speichere(String quellPfad) async {
    final quelle = File(quellPfad);
    final verzeichnis = await _logoVerzeichnis();
    final endung = p.extension(quellPfad).toLowerCase();
    final sichereEndung = _erlaubteEndungen.contains(endung) ? endung : '.png';

    final zielPfad = p.join(
      verzeichnis.path,
      'firmenlogo-${const Uuid().v4()}$sichereEndung',
    );

    final ziel = await quelle.copy(zielPfad);
    return ziel.path;
  }

  @override
  Future<void> entferne(String? pfad) async {
    if (pfad == null) return;

    try {
      final verzeichnis = await _logoVerzeichnis();
      if (!p.isWithin(verzeichnis.path, pfad)) return;

      final datei = File(pfad);
      if (await datei.exists()) {
        await datei.delete();
      }
    } on FileSystemException {
      // Aufräumen darf den Ablauf nicht blockieren.
    }
  }

  Future<Directory> _logoVerzeichnis() async {
    final dokumente = await _dokumenteVerzeichnis();
    final verzeichnis = Directory(p.join(dokumente.path, _unterverzeichnis));

    await verzeichnis.create(recursive: true);
    return verzeichnis;
  }
}
