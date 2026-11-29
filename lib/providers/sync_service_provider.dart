import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/database_provider.dart';
import '../services/sync_service.dart';
import 'auth_provider.dart';

/// Zugriff auf den Sync-Service (Outbox + Flush).
final syncServiceProvider = Provider<SyncService>(
  (ref) =>
      SyncService(ref.read(appDatabaseProvider), ref.read(apiClientProvider)),
);
