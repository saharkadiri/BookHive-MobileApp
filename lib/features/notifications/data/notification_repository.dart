import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/database/db_helper.dart';
import '../../../core/models/notification_model.dart';
import '../../../core/utils/network_errors.dart';

class NotificationRepository {
  final DbHelper _db;
  final SupabaseClient _supabase;

  NotificationRepository(this._db, this._supabase);

  Future<List<NotificationModel>> fetchNotifications() async {
    await _db.init();
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return const [];
    if (_db.notificationCacheOwnerId != userId) {
      _db.notifications.clear();
      _db.notificationCacheOwnerId = userId;
      await _db.persistAll();
    }
    try {
      final rows = await _supabase
          .from('notifications')
          .select()
          .eq('recipient_id', userId)
          .order('created_at', ascending: false)
          .limit(100);
      _db.notifications
        ..clear()
        ..addAll(
          rows.map(NotificationModel.fromRow).whereType<NotificationModel>(),
        );
      await _db.persistAll();
    } catch (error) {
      if (!isOfflineError(error)) rethrow;
    }
    return List.unmodifiable(_db.notifications);
  }

  /// Creates reminders for books left unread for a few days.
  Future<void> refreshReadingReminders() async {
    if (_supabase.auth.currentUser == null) return;
    try {
      await _supabase.rpc<dynamic>('refresh_reading_reminders');
    } on Exception catch (error) {
      debugPrint('Reading reminders were not refreshed: $error');
    }
  }

  Future<void> markAsRead(String id) => _supabase
      .from('notifications')
      .update({'is_read': true}).eq('id', id);

  Future<void> markAllAsRead() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;
    await _supabase
        .from('notifications')
        .update({'is_read': true})
        .eq('recipient_id', userId)
        .eq('is_read', false);
  }

  Future<void> removeNotification(String id) =>
      _supabase.from('notifications').delete().eq('id', id);
}
