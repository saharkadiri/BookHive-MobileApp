import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timezone/timezone.dart' as tz;

import '../config/app_config.dart';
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

/// Push messages. Nothing here may hold up the first screen: Firebase and the
/// permission question can take forever, so [start] runs after it.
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
  static final _localNotifications = FlutterLocalNotificationsPlugin();
  static final _taps = StreamController<Map<String, dynamic>>.broadcast();
  static final _foregroundMessages =
      StreamController<RemoteMessage>.broadcast();

  static final _registration = PushRegistration(
    register: () => FirebaseMessaging.instance.register(),
    save: _saveDevice,
    isOnline: _isOnline,
    currentUserId: () => Supabase.instance.client.auth.currentUser?.id,
  );

  static bool _starting = false;
  static bool _listening = false;
  static Future<void>? _localNotificationsReady;
  static bool _allowed = false;
  static AppLifecycleListener? _lifecycle;

  /// A tapped alert nobody has opened yet.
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

  /// Sets up push messages. Safe to call again when a part failed.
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
    try {
      if (_hasPush) {
        await _startMessaging();
        final settings = await FirebaseMessaging.instance.requestPermission();
        _allow(settings);
      }
    } catch (error) {
      debugPrint('Firebase startup failed: $error');
    }
    _starting = false;
  }

  static Future<void> _onResume() async {
    if (!_hasPush) return;
    if (!_listening) return start();
    try {
      // The reader may have allowed alerts in the phone settings.
      _allow(await FirebaseMessaging.instance.getNotificationSettings());
    } catch (error) {
      debugPrint('Push check skipped: $error');
    }
  }

  static void _allow(NotificationSettings settings) {
    _allowed = settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
    if (_allowed) unawaited(_registration.resume());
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

  /// True for a reading reminder when the phone reminds of that book itself.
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

  // Android only accepts 32-bit ids.
  static int _notificationId() =>
      DateTime.now().millisecondsSinceEpoch.remainder(0x7fffffff);

  static Map<String, dynamic> _decodePayload(String? payload) {
    try {
      final data = jsonDecode(payload ?? '');
      if (data is Map<String, dynamic>) return data;
    } on FormatException {
      // An alert without data has no target.
    }
    return const {};
  }

  static Future<bool> _alertsAllowed() async {
    if (!_hasAlerts) return false;
    final android = _localNotifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return await android?.areNotificationsEnabled() ?? true;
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
      // A moment in time, so it does not matter which zone names it.
      scheduledDate: tz.TZDateTime.from(at, tz.UTC),
      notificationDetails: const NotificationDetails(android: _alertDetails),
      // Exact alarms would need another permission.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: jsonEncode(data),
    );
  }

  static Future<void> _cancelAlert(int id) async {
    if (!_hasAlerts) return;
    await _startLocalNotifications();
    await _localNotifications.cancel(id: id);
  }

  static Future<bool> _isOnline() async {
    try {
      final host = Uri.parse(AppConfig.supabaseUrl).host;
      final found = await InternetAddress.lookup(host)
          .timeout(const Duration(seconds: 5));
      return found.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Saves this phone for the reader who just signed in.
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

/// The alarms of this phone.
class LocalAlarms implements PhoneAlarms {
  const LocalAlarms();

  @override
  Future<bool> isAllowed() => FcmService._alertsAllowed();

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
