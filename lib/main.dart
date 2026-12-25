import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'app.dart';
import 'core/services/fcm_service.dart';
import 'core/services/service_locator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Algeria writes dates in Arabic with 0-9, like the rest of the app.
  DateFormat.useNativeDigitsByDefaultFor('ar', false);
  // Only reads what is saved on the phone. Anything that can wait for the
  // network, Firebase or the reader belongs after the first screen.
  await ServiceLocator.setup();
  runApp(const BookHiveApp());
  WidgetsBinding.instance
      .addPostFrameCallback((_) => unawaited(FcmService.start()));
}
