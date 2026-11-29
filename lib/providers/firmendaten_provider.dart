import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../core/database/database_provider.dart';
import '../models/firmendaten.dart';

const _firmendatenKey = 'firmendaten';

/// Firmendaten (lokal pro Gerät gespeichert).
final firmendatenProvider =
    AsyncNotifierProvider<FirmendatenNotifier, Firmendaten>(
      FirmendatenNotifier.new,
    );

class FirmendatenNotifier extends AsyncNotifier<Firmendaten> {
  AppDatabase get _db => ref.read(appDatabaseProvider);

  @override
  Future<Firmendaten> build() async {
    final gespeichert = await _db.metaLesen(_firmendatenKey);

    if (gespeichert == null || gespeichert.isEmpty) {
      return const Firmendaten();
    }

    try {
      final daten = jsonDecode(gespeichert);
      return daten is Map<String, dynamic>
          ? Firmendaten.ausJson(daten)
          : const Firmendaten();
    } on FormatException {
      return const Firmendaten();
    }
  }

  Future<Object?> speichern(Firmendaten firmendaten) async {
    final vorher = state;

    try {
      await _db.metaSchreiben(
        _firmendatenKey,
        jsonEncode(firmendaten.toJson()),
      );
      state = AsyncData(firmendaten);
      return null;
    } catch (fehler) {
      state = vorher;
      return fehler;
    }
  }
}
