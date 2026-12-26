import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/app_config.dart';

bool isOfflineError(Object error) =>
    error is ClientException ||
    error is TimeoutException ||
    error is AuthRetryableFetchException;

Future<bool> hasInternet() async {
  try {
    final host = Uri.parse(AppConfig.supabaseUrl).host;
    final found =
        await InternetAddress.lookup(host).timeout(const Duration(seconds: 5));
    return found.isNotEmpty;
  } catch (_) {
    return false;
  }
}

String errorMessage(Object error) {
  if (isOfflineError(error)) {
    return 'No connection. Check your internet and try again.';
  }
  return switch (error) {
    PostgrestException(:final message) => message,
    AuthException(:final message) => message,
    StorageException(:final message) => message,
    StateError(:final message) => message,
    _ => error.toString(),
  };
}
