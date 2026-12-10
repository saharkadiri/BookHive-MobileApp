import '../../../core/database/db_helper.dart';
import '../../../core/models/notification_model.dart';
import '../../../core/models/return_result.dart';
import '../../../core/services/api_client.dart';
import '../../../core/services/fcm_service.dart';

/// Repository managing user notifications and FCM push integration.
class NotificationRepository {
  final DbHelper _db;
  final ApiClient _api;
  final FcmService _fcm;

  NotificationRepository(this._db, this._api, this._fcm);

  Future<List<NotificationModel>> fetchNotifications() async {
    await _db.init();
    try {
      final res = await _api.getJson('/api/notifications');
      final remote = (res['notifications'] as List<dynamic>)
          .map((e) => NotificationModel.fromJson(e as Map<String, dynamic>))
          .toList();
      if (remote.isNotEmpty) {
        _db.notifications
          ..clear()
          ..addAll(remote);
        await _db.persistAll();
      }
    } catch (_) {}
    return List.unmodifiable(_db.notifications);
  }

  Future<List<NotificationModel>> markAsRead(String id) async {
    for (int i = 0; i < _db.notifications.length; i++) {
      if (_db.notifications[i].id == id) {
        _db.notifications[i] = _db.notifications[i].copyWith(isRead: true);
      }
    }
    await _db.persistAll();
    try {
      await _api.postJson('/api/notifications/$id/read', {});
    } catch (_) {}
    return List.unmodifiable(_db.notifications);
  }

  Future<List<NotificationModel>> markAllAsRead() async {
    for (int i = 0; i < _db.notifications.length; i++) {
      _db.notifications[i] = _db.notifications[i].copyWith(isRead: true);
    }
    await _db.persistAll();
    try {
      await _api.postJson('/api/notifications/read-all', {});
    } catch (_) {}
    return List.unmodifiable(_db.notifications);
  }

  Future<ReturnResult<List<NotificationModel>>> triggerTestPush(
    String userId,
  ) {
    return _fcm.triggerTestPush(userId: userId);
  }
}
