import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/firmen_logo_service.dart';

final firmenLogoServiceProvider = Provider<FirmenLogoService>(
  (ref) => LokalerFirmenLogoService(),
);
