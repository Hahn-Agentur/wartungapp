import 'package:wartungs_app/services/komponenten_foto_service.dart';

class FakeKomponentenFotoService implements KomponentenFotoService {
  int _zaehler = 0;

  @override
  Future<String> speichere(String komponenteId, String quellPfad) async {
    return quellPfad;
  }

  @override
  Future<String> speichereBytes(
    String komponenteId,
    List<int> bytes,
    String endung,
  ) async {
    _zaehler++;
    return '/tmp/server-foto-$komponenteId-$_zaehler$endung';
  }

  @override
  Future<void> entferne(String? pfad) async {}

  @override
  String mimeTypFuer(String pfad) => 'image/jpeg';
}
