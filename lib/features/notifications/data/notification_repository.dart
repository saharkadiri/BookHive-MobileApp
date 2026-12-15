import 'dart:async';

import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/database/db_helper.dart';
import '../../../core/models/notification_model.dart';

class NotificationRepository {
  final DbHelper _db;
  final SupabaseClient _supabase;

  NotificationRepository(this._db, this._supabase);

  Future<List<NotificationModel>> fetchNotifications() async {
    await _db.init();
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return const [];
    }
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
          .order('created_at', ascending: false);
      final notifications = rows
          .map((row) => _notificationFromRow(Map<String, dynamic>.from(row)))
          .toList();
      _db.notifications
        ..clear()
        ..addAll(notifications);
      _db.notificationCacheOwnerId = userId;
      await _db.persistAll();
      return List.unmodifiable(notifications);
    } on ClientException {
      if (_db.notificationCacheOwnerId == userId) {
        return List.unmodifiable(_db.notifications);
      }
      rethrow;
    } on TimeoutException {
      if (_db.notificationCacheOwnerId == userId) {
        return List.unmodifiable(_db.notifications);
      }
      rethrow;
    }
  }

  Future<List<NotificationModel>> markAsRead(String id) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return const [];
    await _supabase
        .from('notifications')
        .update({'is_read': true})
        .eq('id', id)
        .eq('recipient_id', userId);
    return fetchNotifications();
  }

  Future<List<NotificationModel>> markAllAsRead() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return const [];
    await _supabase
        .from('notifications')
        .update({'is_read': true})
        .eq('recipient_id', userId)
        .eq('is_read', false);
    return fetchNotifications();
  }

  Future<List<NotificationModel>> removeNotification(String id) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return const [];
    await _supabase
        .from('notifications')
        .delete()
        .eq('id', id)
        .eq('recipient_id', userId);
    return fetchNotifications();
  }

  NotificationModel _notificationFromRow(Map<String, dynamic> row) {
    final createdAt = DateTime.tryParse(row['created_at']?.toString() ?? '') ??
        DateTime.now().toUtc();
    final localCreatedAt = createdAt.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(
      localCreatedAt.year,
      localCreatedAt.month,
      localCreatedAt.day,
    );
    final group = day == today
        ? 'TODAY'
        : day == today.subtract(const Duration(days: 1))
            ? 'YESTERDAY'
            : '${localCreatedAt.day}/${localCreatedAt.month}/${localCreatedAt.year}';
    final name = row['actor_name'] as String? ?? '';
    final parts = name.trim().split(RegExp(r'\s+'));
    final initials = parts.isEmpty || parts.first.isEmpty
        ? 'BH'
        : parts.length == 1
            ? parts.first[0].toUpperCase()
            : '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    final created = createdAt.toLocal();
    final elapsed = DateTime.now().difference(created);
    final ago = elapsed.inMinutes < 1
        ? 'Just now'
        : elapsed.inHours < 1
            ? '${elapsed.inMinutes}m ago'
            : elapsed.inDays < 1
                ? '${elapsed.inHours}h ago'
                : '${elapsed.inDays}d ago';
    return NotificationModel(
      id: row['id'] as String,
      type: NotificationType.values.firstWhere(
        (type) => type.name == row['type'],
        orElse: () => NotificationType.reviewLiked,
      ),
      groupLabel: group,
      actorInitials: initials,
      actorName: name,
      bodyPrefix: row['body_prefix'] as String? ?? '',
      primaryBold: row['primary_bold'] as String?,
      middleText: row['middle_text'] as String?,
      secondaryBold: row['secondary_bold'] as String?,
      bodySuffix: row['body_suffix'] as String?,
      categoryTag: row['category_tag'] as String?,
      actionLabel: row['action_label'] as String?,
      contactPhone: row['contact_phone'] as String?,
      timeAgo: ago,
      targetBookId: row['target_book_id'] as String?,
      targetListingId: row['target_listing_id'] as String?,
      targetPostId: row['target_post_id'] as String?,
      proposalNote: row['proposal_note'] as String?,
      isRead: row['is_read'] as bool? ?? false,
    );
  }
}
