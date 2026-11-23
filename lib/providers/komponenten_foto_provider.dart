import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/komponenten_foto_service.dart';

final komponentenFotoServiceProvider = Provider<KomponentenFotoService>((ref) {
  return LokalerKomponentenFotoService();
});
