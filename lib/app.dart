import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import 'core/localization/locale_cubit.dart';
import 'core/router/app_router.dart';
import 'core/router/app_routes.dart';
import 'core/services/fcm_service.dart';
import 'core/services/service_locator.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_cubit.dart';
import 'features/auth/logic/auth_bloc.dart';
import 'features/community/logic/community_bloc.dart';
import 'features/discovery/logic/book_catalog_bloc.dart';
import 'features/library/logic/library_bloc.dart';
import 'features/notifications/logic/notifications_bloc.dart';
import 'features/profile/logic/goals_cubit.dart';
import 'features/store/logic/store_bloc.dart';
import 'l10n/app_localizations.dart';

class BookHiveApp extends StatefulWidget {
  const BookHiveApp({super.key});

  @override
  State<BookHiveApp> createState() => _BookHiveAppState();
}

class _BookHiveAppState extends State<BookHiveApp> {
  late final GoRouter _router;
  StreamSubscription<Map<String, dynamic>>? _fcmTapSub;

  @override
  void initState() {
    super.initState();
    _router = AppRouter.createRouter(
      initiallyLoggedIn: ServiceLocator.isAuthenticated,
    );
    _fcmTapSub = FcmService.onNotificationTap.listen((_) {
      if (ServiceLocator.isAuthenticated) {
        _router.push(AppRoutes.notifications);
      }
    });
  }

  @override
  void dispose() {
    _fcmTapSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ThemeCubit()),
        BlocProvider(create: (_) => LocaleCubit()..loadSavedLocale()),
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
          create: (_) =>
              StoreBloc(ServiceLocator.store)..add(const StoreLoadRequested()),
        ),
        BlocProvider(
          create: (_) => CommunityBloc(ServiceLocator.community)
            ..add(const CommunityLoadRequested()),
        ),
        BlocProvider(
          create: (_) => NotificationsBloc(ServiceLocator.notifications)
            ..add(const NotificationsLoadRequested()),
        ),
        BlocProvider(
          create: (_) => GoalsCubit()..loadForUser(),
        ),
      ],
      child: BlocListener<AuthBloc, AuthState>(
        listenWhen: (prev, curr) => prev.user?.id != curr.user?.id,
        listener: (context, authState) {
          final u = authState.user;
          context.read<GoalsCubit>().loadForUser(
                userId: u?.id,
                initialYearly: u?.yearlyGoalTarget ?? 0,
                initialMonthly: u?.monthlyGoalTarget ?? 0,
              );
          context.read<LibraryBloc>().add(const LibraryLoadRequested());
          context.read<CommunityBloc>().add(const CommunityLoadRequested());
          context
              .read<NotificationsBloc>()
              .add(const NotificationsLoadRequested());
          if (u != null) {
            FcmService.syncTokenForUser(sl<SupabaseClient>(), u.id);
          }
        },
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
      ),
    );
  }
}
