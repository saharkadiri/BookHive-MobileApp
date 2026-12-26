class AppConfig {
  const AppConfig._();

  static const bool enableSpoilerBlurInPosts = true;

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://frtkiomfqrfbpofvlvcn.supabase.co',
  );
  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_zw4NMaNH2gLF6FYobMVA7w_WE_OVZHn',
  );
  static const String linkUrl = 'https://bookhive-9333c.web.app';
  static const String authRedirectUrl = 'com.example.bookhive://login-callback';
}
