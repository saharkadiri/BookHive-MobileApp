import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'app.dart';
import 'core/services/fcm_service.dart';
import 'core/services/service_locator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  DateFormat.useNativeDigitsByDefaultFor('ar', false);
  await ServiceLocator.setup();
  runApp(const BookHiveApp());
  WidgetsBinding.instance
      .addPostFrameCallback((_) => unawaited(FcmService.start()));
}
