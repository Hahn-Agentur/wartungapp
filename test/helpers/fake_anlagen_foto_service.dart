import 'package:wartungs_app/services/anlagen_foto_service.dart';

class FakeAnlagenFotoService implements AnlagenFotoService {
  final Map<String, String> pfade = {};

  var _zaehler = 0;

  @override
  Future<Map<String, String>> ladePfade() async => Map.of(pfade);

  @override
  Future<String> speichere(String anlagenId, String quellPfad) async {
    _zaehler++;
    final ziel = 'fake://anlagenfoto/$anlagenId-$_zaehler';
    pfade[anlagenId] = ziel;
    return ziel;
  }

  @override
  Future<String> speichereBytes(
    String anlagenId,
    List<int> bytes,
    String endung,
  ) async {
    _zaehler++;
    final ziel = 'fake://anlagenfoto/$anlagenId-$_zaehler$endung';
    pfade[anlagenId] = ziel;
    return ziel;
  }

  @override
  Future<void> entferne(String anlagenId, String? pfad) async {
    pfade.remove(anlagenId);
  }
}
