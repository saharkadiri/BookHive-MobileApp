import 'dart:async';
import 'dart:convert';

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
  static String? _registrationId;
  static StreamSubscription<String>? _registrationSub;

  static String? get registrationId => _registrationId;

  /// The alert that opened the app, read before anything listens.
  static Map<String, dynamic>? _launchTap;

  static Stream<Map<String, dynamic>> get onNotificationTap async* {
    final launchTap = _launchTap;
    _launchTap = null;
    if (launchTap != null) yield launchTap;
    yield* _notificationTapController.stream;
  }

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

      _registrationSub?.cancel();
      _registrationSub = messaging.onRegistered.listen((id) {
        _registrationId = id;
        final userId = Supabase.instance.client.auth.currentUser?.id;
        if (userId != null) {
          syncTokenForUser(Supabase.instance.client, userId);
        }
      });
      try {
        await messaging.register();
      } catch (error) {
        debugPrint('FCM registration failed: $error');
      }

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
          id: _notificationId(),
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
          payload: jsonEncode(message.data),
        );
      });

      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        _notificationTapController.add(message.data);
      });

      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        _launchTap = initialMessage.data;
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
        _notificationTapController.add(_decodePayload(response.payload));
      },
    );
    final launch = await _localNotifications.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      _launchTap = _decodePayload(launch?.notificationResponse?.payload);
    }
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

  // Android only accepts 32-bit ids.
  static int _notificationId() =>
      DateTime.now().millisecondsSinceEpoch.remainder(0x7fffffff);

  static Map<String, dynamic> _decodePayload(String? payload) {
    try {
      final data = jsonDecode(payload ?? '');
      if (data is Map<String, dynamic>) return data;
    } on FormatException {
      // The test notification has no target.
    }
    return const {};
  }

  static Future<void> showTestNotification({
    required String title,
    required String body,
  }) async {
    await _localNotifications.show(
      id: _notificationId(),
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

  static Future<void> syncTokenForUser(
    SupabaseClient supabase,
    String userId,
  ) async {
    if (userId.isEmpty) return;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final registrationId = _registrationId;
      if (registrationId == null || registrationId.isEmpty) return;
      await supabase.from('user_fcm_tokens').upsert(
        {
          'user_id': userId,
          'token': registrationId,
          'platform': 'android',
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        onConflict: 'user_id,token',
      );
    } catch (error) {
      debugPrint('FCM token sync skipped: $error');
    }
  }

  static Future<void> forgetUser(String userId) async {
    final registrationId = _registrationId;
    if (registrationId == null) return;
    try {
      await Supabase.instance.client
          .from('user_fcm_tokens')
          .delete()
          .eq('user_id', userId)
          .eq('token', registrationId);
    } catch (error) {
      debugPrint('FCM token removal skipped: $error');
    }
  }
}
