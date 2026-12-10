import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/db_helper.dart';
import '../models/notification_model.dart';
import '../models/return_result.dart';
import 'api_client.dart';

@pragma('vm:entry-point')
Future<void> bookHiveFcmBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

/// Minimal Firebase Cloud Messaging + Local Notifications service for Sprint 1.
class FcmService {
  static const _kDeviceTokenKey = 'bookhive_fcm_device_token';
  static const _channelId = 'bookhive_high_importance';
  static const _channelName = 'BookHive Notifications';

  final ApiClient _api;
  final DbHelper _db;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  String? _token;
  bool _firebaseReady = false;
  bool _initialized = false;

  FcmService(this._api, this._db);

  String? get token => _token;
  bool get isFirebaseConfigured => _firebaseReady;

  Future<void> init({String userId = 'u_lina'}) async {
    if (_initialized) return;
    _initialized = true;

    await _initLocalNotifications();

    final prefs = await SharedPreferences.getInstance();
    try {
      await Firebase.initializeApp();
      _firebaseReady = true;

      FirebaseMessaging.onBackgroundMessage(bookHiveFcmBackgroundHandler);
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      _token = await messaging.getToken();

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final notif = message.notification;
        if (notif != null) {
          showLocalNotification(
            title: notif.title ?? 'BookHive',
            body: notif.body ?? 'New activity in your hive.',
          );
        }
      });

      messaging.onTokenRefresh.listen((newToken) {
        _token = newToken;
        _registerWithBackend(newToken, userId);
      });
    } catch (_) {
      // No google-services.json configured yet; use persistent Sprint 1 dev token
      _firebaseReady = false;
    }

    if (_token == null || _token!.isEmpty) {
      var saved = prefs.getString(_kDeviceTokenKey);
      if (saved == null || saved.isEmpty) {
        saved = 'dev-local-${DateTime.now().millisecondsSinceEpoch}';
        await prefs.setString(_kDeviceTokenKey, saved);
      }
      _token = saved;
    }

    await _registerWithBackend(_token!, userId);
  }

  Future<void> _initLocalNotifications() async {
    if (kIsWeb) return;
    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidSettings);
      await _localNotifications.initialize(settings: initSettings);

      const channel = AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: 'Exchange proposals, listing activity, and book buzz.',
        importance: Importance.high,
      );
      final androidPlugin =
          _localNotifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(channel);
      await androidPlugin?.requestNotificationsPermission();
    } catch (_) {
      // Ignore on unsupported desktop/test platforms
    }
  }

  Future<void> _registerWithBackend(String token, String userId) async {
    try {
      await _api.postJson('/api/fcm/register', {
        'token': token,
        'userId': userId,
        'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
        'deviceLabel': _firebaseReady ? 'FCM Device' : 'BookHive Emulator',
      });
    } catch (_) {
      // Server may be offline; registration will retry on next launch/sync
    }
  }

  Future<void> showLocalNotification({
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return;
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          importance: Importance.high,
          priority: Priority.high,
        ),
      );
      await _localNotifications.show(
        id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title: title,
        body: body,
        notificationDetails: details,
      );
    } catch (_) {}
  }

  /// Sends a test push via backend (and shows an immediate local banner).
  Future<ReturnResult<List<NotificationModel>>> triggerTestPush({
    required String userId,
  }) async {
    final activeToken = _token ?? 'dev-local-fallback';
    const title = 'BookHive Buzz';
    const body = 'New swap interest in your hive! Tap Notifications to check.';

    try {
      final res = await _api.postJson('/api/fcm/test-push', {
        'token': activeToken,
        'userId': userId,
        'title': title,
        'body': body,
      });
      final list = (res['notifications'] as List<dynamic>? ?? [])
          .map((e) => NotificationModel.fromJson(e as Map<String, dynamic>))
          .toList();
      if (list.isNotEmpty) {
        _db.notifications
          ..clear()
          ..addAll(list);
        await _db.persistAll();
      }
      await showLocalNotification(title: title, body: body);
      return ReturnResult.ok(
        message: 'Push notification sent via backend & device notified!',
        data: List.unmodifiable(_db.notifications),
      );
    } catch (_) {
      // Offline fallback: record locally & show local notification
      final localNotif = NotificationModel(
        id: 'notif_${DateTime.now().millisecondsSinceEpoch}',
        type: NotificationType.listingSaved,
        groupLabel: 'TODAY',
        actorInitials: 'BH',
        actorName: title,
        bodyPrefix: ' — $body',
        categoryTag: 'PUSH',
        actionLabel: 'Local Sprint 1 preview',
        timeAgo: 'Just now',
        isRead: false,
      );
      _db.notifications.insert(0, localNotif);
      await _db.persistAll();
      await showLocalNotification(title: title, body: body);
      return ReturnResult.ok(
        message: 'Local push notification triggered (server offline).',
        data: List.unmodifiable(_db.notifications),
      );
    }
  }
}
