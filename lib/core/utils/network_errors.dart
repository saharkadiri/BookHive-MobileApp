import 'dart:async';

import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart';

/// True when the request never reached the server, so it can be retried later.
bool isOfflineError(Object error) =>
    error is ClientException ||
    error is TimeoutException ||
    error is AuthRetryableFetchException;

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
