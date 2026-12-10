import 'package:get_it/get_it.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/community/data/community_repository.dart';
import '../../features/discovery/data/book_repository.dart';
import '../../features/library/data/library_repository.dart';
import '../../features/notifications/data/notification_repository.dart';
import '../../features/store/data/store_repository.dart';
import '../database/db_helper.dart';
import 'api_client.dart';
import 'fcm_service.dart';
import 'sync_service.dart';

final GetIt sl = GetIt.instance;

/// Centralized GetIt dependency injection container for BookHive services & repositories.
class ServiceLocator {
  ServiceLocator._();

  static bool _ready = false;

  static Future<void> setup({String? apiBaseUrl}) async {
    if (_ready) return;

    await DbHelper.instance.init();

    sl
      ..registerSingleton<DbHelper>(DbHelper.instance)
      ..registerLazySingleton<ApiClient>(() => ApiClient(baseUrl: apiBaseUrl))
      ..registerLazySingleton<SyncService>(
        () => SyncService(sl<DbHelper>(), sl<ApiClient>()),
      )
      ..registerLazySingleton<FcmService>(
        () => FcmService(sl<ApiClient>(), sl<DbHelper>()),
      )
      ..registerLazySingleton<AuthRepository>(
        () => AuthRepository(sl<DbHelper>(), sl<ApiClient>()),
      )
      ..registerLazySingleton<BookRepository>(
        () => BookRepository(sl<DbHelper>(), sl<ApiClient>()),
      )
      ..registerLazySingleton<LibraryRepository>(
        () => LibraryRepository(sl<DbHelper>(), sl<ApiClient>()),
      )
      ..registerLazySingleton<StoreRepository>(
        () => StoreRepository(sl<DbHelper>(), sl<ApiClient>()),
      )
      ..registerLazySingleton<CommunityRepository>(
        () => CommunityRepository(sl<DbHelper>(), sl<ApiClient>()),
      )
      ..registerLazySingleton<NotificationRepository>(
        () => NotificationRepository(
          sl<DbHelper>(),
          sl<ApiClient>(),
          sl<FcmService>(),
        ),
      );

    await sl<FcmService>().init(userId: DbHelper.instance.currentUser.id);
    _ready = true;
  }

  static AuthRepository get auth => sl<AuthRepository>();
  static BookRepository get books => sl<BookRepository>();
  static LibraryRepository get library => sl<LibraryRepository>();
  static StoreRepository get store => sl<StoreRepository>();
  static CommunityRepository get community => sl<CommunityRepository>();
  static NotificationRepository get notifications => sl<NotificationRepository>();
  static SyncService get sync => sl<SyncService>();
  static FcmService get fcm => sl<FcmService>();
}
