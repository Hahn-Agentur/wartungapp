import 'package:wartungs_app/services/komponenten_foto_service.dart';

class FakeKomponentenFotoService implements KomponentenFotoService {
  @override
  Future<String> speichere(String komponenteId, String quellPfad) async {
    return quellPfad;
  }

  @override
  Future<void> entferne(String? pfad) async {}

  @override
  String mimeTypFuer(String pfad) => 'image/jpeg';
}
