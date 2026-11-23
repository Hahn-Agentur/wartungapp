import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/database_provider.dart';
import '../services/anlagen_foto_service.dart';

final anlagenFotoServiceProvider = Provider<AnlagenFotoService>((ref) {
  return LokalerAnlagenFotoService(ref.watch(appDatabaseProvider));
});
