import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@pragma('vm:entry-point')
Future<void> bookHiveFcmBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (error) {
    debugPrint('FCM background Firebase init failed: $error');
  }
}

class FcmService {
  FcmService._();

  static const _topic = 'bookhive-testers';
  static const _channelId = 'bookhive_notifications';
  static const _channelName = 'BookHive notifications';
  static final _localNotifications = FlutterLocalNotificationsPlugin();
  static final _notificationTapController =
      StreamController<Map<String, dynamic>>.broadcast();
  static final _foregroundMessageController =
      StreamController<RemoteMessage>.broadcast();

  static bool _initialized = false;
  static bool _localNotificationsInitialized = false;
  static String? _currentToken;
  static StreamSubscription<String>? _tokenRefreshSub;

  static String? get currentToken => _currentToken;
  static Stream<Map<String, dynamic>> get onNotificationTap =>
      _notificationTapController.stream;
  static Stream<RemoteMessage> get onForegroundMessage =>
      _foregroundMessageController.stream;

  static Future<void> initialize() async {
    if (_initialized) return;

    try {
      await initializeLocalNotifications();

      FirebaseMessaging.onBackgroundMessage(bookHiveFcmBackgroundHandler);

      final messaging = FirebaseMessaging.instance;
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        debugPrint('FCM notification permission was denied.');
        _initialized = true;
        return;
      }

      try {
        _currentToken = await messaging.getToken();
      } catch (error) {
        debugPrint('FCM getToken failed: $error');
      }

      _tokenRefreshSub?.cancel();
      _tokenRefreshSub = messaging.onTokenRefresh.listen((token) {
        _currentToken = token;
      });

      FirebaseMessaging.onMessage.listen((message) {
        _foregroundMessageController.add(message);
        final title = message.notification?.title ??
            message.data['title']?.toString() ??
            'BookHive';
        final body = message.notification?.body ??
            message.data['body']?.toString() ??
            '';
        if (message.notification == null && body.isEmpty) return;

        _localNotifications.show(
          id: message.messageId?.hashCode ??
              DateTime.now().millisecondsSinceEpoch,
          title: title,
          body: body,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              _channelId,
              _channelName,
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
          payload: message.data['type']?.toString(),
        );
      });

      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        _notificationTapController.add(message.data);
      });

      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        _notificationTapController.add(initialMessage.data);
      }

      try {
        await messaging.subscribeToTopic(_topic);
      } catch (error) {
        debugPrint('FCM topic subscription failed: $error');
      }
      _initialized = true;
    } catch (error) {
      debugPrint('FCM initialization failed: $error');
    }
  }

  static Future<void> initializeLocalNotifications() async {
    if (_localNotificationsInitialized) return;
    const initializationSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await _localNotifications.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (response) {
        _notificationTapController.add({'payload': response.payload});
      },
    );
    const channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: 'BookHive updates and exchange proposal notifications.',
      importance: Importance.high,
    );
    final androidNotifications =
        _localNotifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidNotifications?.createNotificationChannel(channel);
    await androidNotifications?.requestNotificationsPermission();
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
    _localNotificationsInitialized = true;
  }

  /// Shows a local notification so delivery and notification permissions can
  /// be checked on a device without a server-side FCM sender.
  static Future<void> showTestNotification({
    required String title,
    required String body,
  }) async {
    await _localNotifications.show(
      id: DateTime.now().millisecondsSinceEpoch.remainder(0x7fffffff),
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription:
              'BookHive updates and exchange proposal notifications.',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: 'test',
    );
  }

  /// Syncs the current device FCM token to Supabase `user_fcm_tokens` when
  /// the table is present; safely logs without crashing if offline or unset.
  static Future<void> syncTokenForUser(
    SupabaseClient supabase,
    String userId,
  ) async {
    if (userId.isEmpty) return;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final token =
          _currentToken ?? await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;
      _currentToken = token;
      await supabase.from('user_fcm_tokens').upsert(
        {
          'user_id': userId,
          'token': token,
          'platform': 'android',
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        onConflict: 'user_id,token',
      );
    } catch (error) {
      debugPrint('FCM token sync skipped: $error');
    }
  }
}
