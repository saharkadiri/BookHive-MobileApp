import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timezone/timezone.dart' as tz;

import '../utils/network_errors.dart';
import 'push_registration.dart';
import 'reading_reminders.dart';
import 'service_locator.dart';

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

  static const _channelId = 'bookhive_notifications';
  static const _channelName = 'BookHive notifications';
  static const _alertDetails = AndroidNotificationDetails(
    _channelId,
    _channelName,
    importance: Importance.high,
    priority: Priority.high,
  );
  static const _phone = MethodChannel('bookhive/notifications');
  static final _localNotifications = FlutterLocalNotificationsPlugin();
  static final _taps = StreamController<Map<String, dynamic>>.broadcast();
  static final _foregroundMessages =
      StreamController<RemoteMessage>.broadcast();

  static final _registration = PushRegistration(
    register: () => FirebaseMessaging.instance.register(),
    save: _saveDevice,
    isOnline: hasInternet,
    currentUserId: () => Supabase.instance.client.auth.currentUser?.id,
  );

  static bool _starting = false;
  static bool _listening = false;
  static Future<void>? _localNotificationsReady;
  static bool _allowed = false;
  static AppLifecycleListener? _lifecycle;

  static Map<String, dynamic>? _waitingTap;

  static Stream<Map<String, dynamic>> get onNotificationTap =>
      Stream.multi((listener) {
        final waiting = _waitingTap;
        _waitingTap = null;
        if (waiting != null) listener.add(waiting);
        listener.onCancel = _taps.stream.listen(listener.add).cancel;
      });

  static Stream<RemoteMessage> get onForegroundMessage =>
      _foregroundMessages.stream;

  static bool get _hasAlerts =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static bool get _hasPush =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> start() async {
    if (_starting || !_hasAlerts) return;
    _starting = true;
    _lifecycle ??= AppLifecycleListener(
      onResume: _onResume,
      onHide: _registration.pause,
    );
    try {
      await _startLocalNotifications();
    } catch (error) {
      debugPrint('Local notification startup failed: $error');
    }
    if (_hasPush) {
      final messaging = _startMessaging().catchError(
        (Object error) => debugPrint('Firebase startup failed: $error'),
      );
      try {
        await _askOnce();
      } catch (error) {
        debugPrint('Notification question failed: $error');
      }
      await messaging;
      await _checkAllowed();
    }
    _starting = false;
  }

  static Future<void> _askOnce() async {
    if (await alertsAllowed()) return;
    if (await _phone.invokeMethod<bool>('isFirstAsk') ?? false) {
      await _android?.requestNotificationsPermission();
    }
  }

  static Future<void> openPhoneSettings() async {
    try {
      await _phone.invokeMethod<void>('openSettings');
    } catch (error) {
      debugPrint('Notification settings did not open: $error');
    }
  }

  static Future<void> _onResume() async {
    if (!_hasPush) return;
    if (!_listening) return start();
    await _checkAllowed();
  }

  static Future<void> _checkAllowed() async {
    try {
      _allowed = _listening && await alertsAllowed();
      if (_allowed) unawaited(_registration.resume());
    } catch (error) {
      debugPrint('Push check skipped: $error');
    }
  }

  static Future<void> _startMessaging() async {
    if (_listening) return;
    if (Firebase.apps.isEmpty) await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(bookHiveFcmBackgroundHandler);

    final messaging = FirebaseMessaging.instance;
    _listening = true;
    messaging.onRegistered.listen(_registration.registered);
    FirebaseMessaging.onMessage.listen(_showMessage);
    FirebaseMessaging.onMessageOpenedApp.listen((m) => _opened(m.data));

    final initialMessage = await messaging.getInitialMessage();
    if (initialMessage != null) _opened(initialMessage.data);
  }

  static void _opened(Map<String, dynamic> data) {
    if (_taps.hasListener) {
      _taps.add(data);
    } else {
      _waitingTap = data;
    }
  }

  static Future<void> _showMessage(RemoteMessage message) async {
    _foregroundMessages.add(message);
    if (await _isSecondReminder(message.data)) return;
    final title = message.notification?.title ??
        message.data['title']?.toString() ??
        'BookHive';
    final body =
        message.notification?.body ?? message.data['body']?.toString() ?? '';
    if (message.notification == null && body.isEmpty) return;

    await _localNotifications.show(
      id: _notificationId(),
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(android: _alertDetails),
      payload: jsonEncode(message.data),
    );
  }

  static Future<bool> _isSecondReminder(Map<String, dynamic> data) async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    final bookId = data['target_book_id'];
    if (data['type'] != 'readingReminder' ||
        userId == null ||
        bookId is! String) {
      return false;
    }
    return !await sl<ReadingReminders>().claimToday(userId, bookId);
  }

  static Future<void> _startLocalNotifications() async {
    try {
      await (_localNotificationsReady ??= _setUpLocalNotifications());
    } catch (_) {
      _localNotificationsReady = null;
      rethrow;
    }
  }

  static Future<void> _setUpLocalNotifications() async {
    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
      onDidReceiveNotificationResponse: (response) =>
          _opened(_decodePayload(response.payload)),
    );
    final launch = await _localNotifications.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      _opened(_decodePayload(launch?.notificationResponse?.payload));
    }
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            _channelName,
            description:
                'BookHive updates and exchange proposal notifications.',
            importance: Importance.high,
          ),
        );
  }

  static int _notificationId() =>
      DateTime.now().millisecondsSinceEpoch.remainder(0x7fffffff);

  static Map<String, dynamic> _decodePayload(String? payload) {
    try {
      final data = jsonDecode(payload ?? '');
      return data is Map<String, dynamic> ? data : const {};
    } on FormatException {
      return const {};
    }
  }

  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      _localNotifications.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  static Future<bool> alertsAreOff() async {
    try {
      return _hasPush && !await alertsAllowed();
    } catch (_) {
      return false;
    }
  }

  static Future<bool> alertsAllowed() async {
    if (!_hasAlerts) return false;
    return await _android?.areNotificationsEnabled() ?? true;
  }

  static Future<void> _scheduleAlert({
    required int id,
    required DateTime at,
    required String text,
    required Map<String, dynamic> data,
  }) async {
    if (!_hasAlerts) return;
    await _startLocalNotifications();
    await _localNotifications.zonedSchedule(
      id: id,
      title: 'BookHive',
      body: text,
      scheduledDate: tz.TZDateTime.from(at, tz.UTC),
      notificationDetails: const NotificationDetails(android: _alertDetails),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: jsonEncode(data),
    );
  }

  static Future<void> _cancelAlert(int id) async {
    if (!_hasAlerts) return;
    await _startLocalNotifications();
    await _localNotifications.cancel(id: id);
  }

  static void syncUser() {
    if (_allowed) unawaited(_registration.run());
  }

  static Future<void> _saveDevice(String userId, String deviceId) =>
      Supabase.instance.client.from('user_fcm_tokens').upsert(
        {
          'user_id': userId,
          'token': deviceId,
          'platform': 'android',
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        onConflict: 'user_id,token',
      );

  static Future<void> forgetUser(String userId) async {
    _registration.forgetSaved();
    final deviceId = _registration.deviceId;
    if (deviceId == null) return;
    try {
      await Supabase.instance.client
          .from('user_fcm_tokens')
          .delete()
          .eq('user_id', userId)
          .eq('token', deviceId);
    } catch (error) {
      debugPrint('FCM token removal skipped: $error');
    }
  }
}

class LocalAlarms implements PhoneAlarms {
  const LocalAlarms();

  @override
  Future<bool> isAllowed() => FcmService.alertsAllowed();

  @override
  Future<void> schedule({
    required int id,
    required DateTime at,
    required String text,
    required Map<String, dynamic> data,
  }) =>
      FcmService._scheduleAlert(id: id, at: at, text: text, data: data);

  @override
  Future<void> cancel(int id) => FcmService._cancelAlert(id);
}
