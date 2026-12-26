import 'package:get_it/get_it.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../features/ads/data/ad_repository.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/community/data/community_repository.dart';
import '../../features/discovery/data/book_repository.dart';
import '../../features/library/data/library_repository.dart';
import '../../features/notifications/data/notification_repository.dart';
import '../../features/premium/data/package_repository.dart';
import '../../features/profile/data/profile_repository.dart';
import '../../features/store/data/exchange_repository.dart';
import '../../features/store/data/store_repository.dart';
import '../database/db_helper.dart';
import '../config/app_config.dart';
import 'fcm_service.dart';
import 'media_service.dart';
import 'reading_reminders.dart';
import 'sync_service.dart';

final GetIt sl = GetIt.instance;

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
      ..registerLazySingleton<ReadingReminders>(
        () => ReadingReminders(const LocalAlarms()),
      )
      ..registerLazySingleton<MediaService>(
        () => MediaService(sl<SupabaseClient>()),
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
        () => StoreRepository(
          sl<DbHelper>(),
          sl<SupabaseClient>(),
          sl<MediaService>(),
        ),
      )
      ..registerLazySingleton<CommunityRepository>(
        () => CommunityRepository(sl<SupabaseClient>(), sl<MediaService>()),
      )
      ..registerLazySingleton<NotificationRepository>(
        () => NotificationRepository(sl<DbHelper>(), sl<SupabaseClient>()),
      )
      ..registerLazySingleton<ExchangeRepository>(
        () => ExchangeRepository(sl<SupabaseClient>()),
      )
      ..registerLazySingleton<ProfileRepository>(
        () => ProfileRepository(sl<SupabaseClient>()),
      )
      ..registerLazySingleton<PackageRepository>(
        () => PackageRepository(sl<SupabaseClient>()),
      )
      ..registerLazySingleton<AdRepository>(
        () => AdRepository(sl<SupabaseClient>(), sl<MediaService>()),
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
  static ExchangeRepository get exchanges => sl<ExchangeRepository>();
  static ProfileRepository get profiles => sl<ProfileRepository>();
  static PackageRepository get packages => sl<PackageRepository>();
  static AdRepository get ads => sl<AdRepository>();
  static ReadingReminders get reminders => sl<ReadingReminders>();
  static SyncService get sync => sl<SyncService>();
}
