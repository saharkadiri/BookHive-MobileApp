import '../../../core/database/db_helper.dart';
import '../../../core/models/notification_model.dart';

class NotificationRepository {
  final DbHelper _db;

  NotificationRepository(this._db);

  Future<List<NotificationModel>> fetchNotifications() async {
    await _db.init();
    return List.unmodifiable(_db.notifications);
  }

  Future<List<NotificationModel>> markAsRead(String id) async {
    for (var index = 0; index < _db.notifications.length; index++) {
      if (_db.notifications[index].id == id) {
        _db.notifications[index] =
            _db.notifications[index].copyWith(isRead: true);
      }
    }
    await _db.persistAll();
    return List.unmodifiable(_db.notifications);
  }

  Future<List<NotificationModel>> markAllAsRead() async {
    for (var index = 0; index < _db.notifications.length; index++) {
      _db.notifications[index] =
          _db.notifications[index].copyWith(isRead: true);
    }
    await _db.persistAll();
    return List.unmodifiable(_db.notifications);
  }
}
