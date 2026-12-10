import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'core/bloc/sync_cubit.dart';
import 'core/database/db_helper.dart';
import 'core/localization/locale_cubit.dart';
import 'core/router/app_router.dart';
import 'core/services/service_locator.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_cubit.dart';
import 'features/auth/logic/auth_bloc.dart';
import 'features/community/logic/community_bloc.dart';
import 'features/discovery/logic/book_catalog_bloc.dart';
import 'features/library/logic/library_bloc.dart';
import 'features/notifications/logic/notifications_bloc.dart';
import 'features/store/logic/store_bloc.dart';
import 'l10n/app_localizations.dart';

class BookHiveApp extends StatefulWidget {
  const BookHiveApp({super.key});

  @override
  State<BookHiveApp> createState() => _BookHiveAppState();
}

class _BookHiveAppState extends State<BookHiveApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = AppRouter.createRouter(
      initiallyLoggedIn: DbHelper.instance.isLoggedIn,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ThemeCubit()),
        BlocProvider(create: (_) => LocaleCubit()..loadSavedLocale()),
        BlocProvider(
          create: (_) => SyncCubit(ServiceLocator.sync)..syncNow(),
        ),
        BlocProvider(
          create: (_) =>
              AuthBloc(ServiceLocator.auth)..add(const AuthCheckRequested()),
        ),
        BlocProvider(
          create: (_) => BookCatalogBloc(ServiceLocator.books)
            ..add(const BooksLoadRequested()),
        ),
        BlocProvider(
          create: (_) => LibraryBloc(ServiceLocator.library)
            ..add(const LibraryLoadRequested()),
        ),
        BlocProvider(
          create: (_) => StoreBloc(ServiceLocator.store)
            ..add(const StoreLoadRequested()),
        ),
        BlocProvider(
          create: (_) => CommunityBloc(ServiceLocator.community)
            ..add(const CommunityLoadRequested()),
        ),
        BlocProvider(
          create: (_) => NotificationsBloc(ServiceLocator.notifications)
            ..add(const NotificationsLoadRequested()),
        ),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return BlocBuilder<LocaleCubit, Locale>(
            builder: (context, locale) {
              return MaterialApp.router(
                title: 'BookHive',
                debugShowCheckedModeBanner: false,
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: themeMode,
                locale: locale,
                routerConfig: _router,
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
              );
            },
          );
        },
      ),
    );
  }
}
