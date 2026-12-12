import 'package:get_it/get_it.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/community/data/community_repository.dart';
import '../../features/discovery/data/book_repository.dart';
import '../../features/library/data/library_repository.dart';
import '../../features/notifications/data/notification_repository.dart';
import '../../features/store/data/store_repository.dart';
import '../database/db_helper.dart';
import '../config/app_config.dart';
import 'sync_service.dart';

final GetIt sl = GetIt.instance;

/// Centralized GetIt dependency injection container for BookHive services & repositories.
class ServiceLocator {
  ServiceLocator._();

  static bool _ready = false;

  static Future<void> setup() async {
    if (_ready) return;

    if (AppConfig.supabaseUrl.isEmpty ||
        AppConfig.supabasePublishableKey.isEmpty) {
      throw StateError('Supabase URL and publishable key must be configured.');
    }
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabasePublishableKey,
      debug: false,
    );
    final supabase = Supabase.instance.client;
    await DbHelper.instance.init();

    sl
      ..registerSingleton<DbHelper>(DbHelper.instance)
      ..registerSingleton<SupabaseClient>(supabase)
      ..registerLazySingleton<SyncService>(
        () => SyncService(sl<DbHelper>(), sl<SupabaseClient>()),
      )
      ..registerLazySingleton<AuthRepository>(
        () => AuthRepository(sl<SupabaseClient>()),
      )
      ..registerLazySingleton<BookRepository>(
        () => BookRepository(sl<DbHelper>(), sl<SupabaseClient>()),
      )
      ..registerLazySingleton<LibraryRepository>(
        () => LibraryRepository(sl<DbHelper>(), sl<SupabaseClient>()),
      )
      ..registerLazySingleton<StoreRepository>(
        () => StoreRepository(sl<DbHelper>(), sl<SupabaseClient>()),
      )
      ..registerLazySingleton<CommunityRepository>(
        () => CommunityRepository(sl<SupabaseClient>()),
      )
      ..registerLazySingleton<NotificationRepository>(
        () => NotificationRepository(sl<DbHelper>(), sl<SupabaseClient>()),
      );

    _ready = true;
  }

  static bool get isAuthenticated =>
      _ready && sl<SupabaseClient>().auth.currentSession != null;

  static AuthRepository get auth => sl<AuthRepository>();
  static BookRepository get books => sl<BookRepository>();
  static LibraryRepository get library => sl<LibraryRepository>();
  static StoreRepository get store => sl<StoreRepository>();
  static CommunityRepository get community => sl<CommunityRepository>();
  static NotificationRepository get notifications =>
      sl<NotificationRepository>();
  static SyncService get sync => sl<SyncService>();
}
