import '../database/db_helper.dart';
import '../models/return_result.dart';
import 'api_client.dart';

/// Coordinates offline-first synchronization between local SQLite DB and REST API.
class SyncService {
  final DbHelper _db;
  final ApiClient _api;
  DateTime? _lastSyncedAt;
  bool _lastSyncOnline = false;

  SyncService(this._db, this._api);

  DateTime? get lastSyncedAt => _lastSyncedAt;
  bool get isBackendReachable => _lastSyncOnline;

  Future<ReturnResult<DateTime>> syncNow() async {
    try {
      final res = await _api.postJson('/api/sync', {
        'mutations': List<Map<String, dynamic>>.from(_db.pendingMutations),
      });
      await _db.applyServerSnapshot(res);
      await _db.clearPendingMutations();
      _lastSyncedAt = DateTime.now();
      _lastSyncOnline = true;
      return ReturnResult.ok(
        message: 'Synced with BookHive server.',
        data: _lastSyncedAt,
      );
    } catch (_) {
      _lastSyncOnline = false;
      return const ReturnResult.error(
        'Server offline — changes saved locally on device.',
      );
    }
  }
}
