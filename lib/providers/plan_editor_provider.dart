import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/plan_editor_service.dart';
import 'auth_provider.dart';

final planEditorServiceProvider = Provider<PlanEditorService>((ref) {
  return PlanEditorService(ref.watch(apiClientProvider));
});
