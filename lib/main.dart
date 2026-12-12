import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'app.dart';
import 'core/services/fcm_service.dart';
import 'core/services/service_locator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    try {
      await FcmService.initializeLocalNotifications();
    } catch (error) {
      debugPrint('Local notification startup failed: $error');
    }
  }
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    try {
      await Firebase.initializeApp();
      await FcmService.initialize();
    } catch (error) {
      debugPrint('Firebase startup failed: $error');
    }
  }
  await ServiceLocator.setup();
  runApp(const BookHiveApp());
}
