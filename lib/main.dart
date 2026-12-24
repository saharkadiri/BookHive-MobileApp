import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'app.dart';
import 'core/services/fcm_service.dart';
import 'core/services/service_locator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Algeria writes dates in Arabic with 0-9, like the rest of the app.
  DateFormat.useNativeDigitsByDefaultFor('ar', false);
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    try {
      await FcmService.initializeLocalNotifications();
    } catch (error) {
      debugPrint('Local notification startup failed: $error');
    }
  }
  // Push notifications use the signed-in account, so Supabase starts first.
  await ServiceLocator.setup();
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    try {
      await Firebase.initializeApp();
      await FcmService.initialize();
    } catch (error) {
      debugPrint('Firebase startup failed: $error');
    }
  }
  runApp(const BookHiveApp());
}
