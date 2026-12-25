import 'dart:async';

import 'package:bookhive_mvp/core/services/push_registration.dart';
import 'package:bookhive_mvp/features/auth/presentation/screens/welcome_screen.dart';
import 'package:bookhive_mvp/main.dart' as app;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_app.dart';

void main() {
  testWidgets('the first screen appears when Firebase never answers',
      (tester) async {
    final asked = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('com.llfbandit.app_links/events'),
      (_) async => null,
    );
    for (final channel in [
      'dev.flutter.pigeon.firebase_core_platform_interface'
          '.FirebaseCoreHostApi.initializeCore',
      'plugins.flutter.io/firebase_messaging',
      'dexterous.com/flutter/local_notifications',
    ]) {
      messenger.setMockMessageHandler(channel, (_) {
        asked.add(channel);
        // Alerts on the phone itself work without internet.
        return channel.startsWith('dexterous')
            ? Future.value(const StandardMethodCodec().encodeSuccessEnvelope(
                null,
              ))
            : Completer<ByteData?>().future;
      });
    }
    SharedPreferences.setMockInitialValues({'bookhive_locale_code': 'en'});

    var started = false;
    await tester.runAsync(() async {
      unawaited(app.main().then((_) => started = true));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await settle(tester);

    expect(started, isTrue);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(asked.any((c) => c.contains('firebase')), isTrue,
        reason: 'push setup must have been tried');
  });

  group('PushRegistration', () {
    late bool online;
    late bool saveWorks;
    late String? user;
    late int registerCalls;
    late List<(String, String)> saved;
    late PushRegistration registration;

    setUp(() {
      online = true;
      saveWorks = true;
      user = 'lina';
      registerCalls = 0;
      saved = [];
      registration = PushRegistration(
        register: () async {
          registerCalls++;
          registration.registered('phone');
        },
        save: (userId, deviceId) async {
          if (!saveWorks) throw StateError('no connection');
          saved.add((userId, deviceId));
        },
        isOnline: () async => online,
        currentUserId: () => user,
      );
    });

    testWidgets('should save the phone once the internet returns',
        (tester) async {
      online = false;
      registration.run();
      await tester.pump(const Duration(minutes: 5));
      expect(registerCalls, 0);

      online = true;
      await tester.pump(PushRegistration.retryAfter);
      await tester.pump();
      expect(saved, [('lina', 'phone')]);

      await tester.pump(const Duration(minutes: 5));
      expect(registerCalls, 1);
      expect(saved, hasLength(1));
    });

    testWidgets('should try again when saving fails', (tester) async {
      saveWorks = false;
      registration.run();
      await tester.pump();
      expect(saved, isEmpty);

      saveWorks = true;
      await tester.pump(PushRegistration.retryAfter);
      await tester.pump();
      expect(registerCalls, 1);
      expect(saved, [('lina', 'phone')]);
    });

    testWidgets('should try again when Firebase never answers', (tester) async {
      var calls = 0;
      final hanging = PushRegistration(
        register: () {
          calls++;
          return Completer<void>().future;
        },
        save: (userId, deviceId) async => saved.add((userId, deviceId)),
        isOnline: () async => true,
        currentUserId: () => user,
      );
      hanging.run();
      await tester.pump(const Duration(seconds: 30));
      await tester.pump(PushRegistration.retryAfter);
      expect(calls, 2);

      // The answer can still come late.
      hanging.registered('phone');
      await tester.pump(const Duration(seconds: 30));
      await tester.pump();
      expect(saved, [('lina', 'phone')]);
    });

    testWidgets('should try again when the app is reopened', (tester) async {
      online = false;
      await registration.run();
      registration.pause();
      online = true;
      await tester.pump(const Duration(minutes: 5));
      expect(registerCalls, 0);

      registration.resume();
      await tester.pump();
      expect(saved, [('lina', 'phone')]);
    });

    testWidgets('should save the phone for each reader who signs in',
        (tester) async {
      user = null;
      await registration.run();
      expect(registerCalls, 1);
      expect(saved, isEmpty);

      user = 'lina';
      await registration.run();
      registration.forgetSaved();
      user = null;
      await registration.run();
      user = 'lina';
      await registration.run();
      expect(saved, [('lina', 'phone'), ('lina', 'phone')]);
    });
  });
}
