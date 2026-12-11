import 'package:flutter/foundation.dart';

class AppConfig {
  const AppConfig._();

  static const String appName = 'BookHive';
  static const String currencySymbol = 'DA';
  static const bool enableDarkModeToggle = true;
  static const bool enableSpoilerBlurInPosts = true;

  static const String _envApiBaseUrl =
      String.fromEnvironment('API_BASE_URL', defaultValue: '');
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://frtkiomfqrfbpofvlvcn.supabase.co',
  );
  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_zw4NMaNH2gLF6FYobMVA7w_WE_OVZHn',
  );
  static const String authRedirectUrl = 'com.example.bookhive://login-callback';

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;

  /// Default REST API URL: 10.0.2.2 for Android emulator, 127.0.0.1 elsewhere.
  static String get defaultApiBaseUrl {
    if (_envApiBaseUrl.isNotEmpty) return _envApiBaseUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }
}
