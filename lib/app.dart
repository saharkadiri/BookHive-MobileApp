import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import 'core/localization/locale_cubit.dart';
import 'core/bloc/async_status.dart';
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
import 'features/notifications/logic/notification_target.dart';
import 'features/notifications/logic/notifications_bloc.dart';
import 'features/premium/logic/packages_cubit.dart';
import 'features/profile/logic/goals_cubit.dart';
import 'features/store/logic/exchange_cubit.dart';
import 'features/store/logic/store_bloc.dart';
import 'l10n/app_localizations.dart';

class BookHiveApp extends StatefulWidget {
  const BookHiveApp({super.key});

  @override
  State<BookHiveApp> createState() => _BookHiveAppState();
}

class _BookHiveAppState extends State<BookHiveApp> {
  late final GoRouter _router;
  late final StreamSubscription<Map<String, dynamic>> _pushTaps;
  late final StreamSubscription<Object> _pushes;
  late final StreamSubscription<Object> _authEvents;

  @override
  void initState() {
    super.initState();
    _router = AppRouter.createRouter(
      initiallyLoggedIn: ServiceLocator.isAuthenticated,
    );
    _pushTaps = FcmService.onNotificationTap.listen((data) {
      if (!ServiceLocator.isAuthenticated) return;
      // An alert can open the app before its first page is there.
      WidgetsBinding.instance
        ..addPostFrameCallback((_) => _router.push(pushTarget(data)))
        ..ensureVisualUpdate();
    });
    _pushes = FcmService.onForegroundMessage.listen((_) => _refreshAlerts());
    _authEvents = sl<SupabaseClient>().auth.onAuthStateChange.listen(
      (data) {
        switch (data.event) {
          case AuthChangeEvent.passwordRecovery:
            _router.go(AppRoutes.resetPassword);
          case AuthChangeEvent.signedOut:
            unawaited(ServiceLocator.reminders.cancelAll());
            _router.go(AppRoutes.welcome);
          default:
        }
      },
      // Broken links are reported by the page that opened them.
      onError: (Object _) {},
    );
  }

  void _refreshAlerts() {
    final context = _router.routerDelegate.navigatorKey.currentContext;
    context?.read<NotificationsBloc>().add(const NotificationsLoadRequested());
  }

  @override
  void dispose() {
    _pushTaps.cancel();
    _pushes.cancel();
    _authEvents.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ThemeCubit()..loadSavedTheme()),
        BlocProvider(create: (_) => LocaleCubit()..loadSavedLocale()),
        BlocProvider(
          create: (_) =>
              AuthBloc(ServiceLocator.auth)..add(const AuthCheckRequested()),
        ),
        BlocProvider(create: (_) => BookCatalogBloc(ServiceLocator.books)),
        BlocProvider(create: (_) => LibraryBloc(ServiceLocator.library)),
        BlocProvider(create: (_) => StoreBloc(ServiceLocator.store)),
        BlocProvider(create: (_) => CommunityBloc(ServiceLocator.community)),
        BlocProvider(
          create: (_) => NotificationsBloc(ServiceLocator.notifications),
        ),
        BlocProvider(create: (_) => GoalsCubit(ServiceLocator.profiles)),
        BlocProvider(create: (_) => ExchangeCubit(ServiceLocator.exchanges)),
        BlocProvider(create: (_) => PackagesCubit(ServiceLocator.packages)),
      ],
      child: _AccountDataLoader(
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

/// Loads everything that belongs to the account when a reader signs in, and
/// refreshes it when the app comes back to the front.
class _AccountDataLoader extends StatefulWidget {
  final Widget child;
  const _AccountDataLoader({required this.child});

  @override
  State<_AccountDataLoader> createState() => _AccountDataLoaderState();
}

class _AccountDataLoaderState extends State<_AccountDataLoader> {
  static const _refreshAfter = Duration(minutes: 2);

  late final AppLifecycleListener _lifecycle;
  DateTime _loadedAt = DateTime.now();

  /// The books in the library when it was last read or changed.
  Set<String>? _libraryBooks;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _onResume);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _onResume() {
    if (context.read<AuthBloc>().state.user == null) return;
    if (DateTime.now().difference(_loadedAt) < _refreshAfter) return;
    _load(accountChanged: false);
  }

  Future<void> _load({required bool accountChanged}) async {
    _loadedAt = DateTime.now();
    final user = context.read<AuthBloc>().state.user;
    final library = context.read<LibraryBloc>();
    final community = context.read<CommunityBloc>();
    final notifications = context.read<NotificationsBloc>();
    final exchanges = context.read<ExchangeCubit>();
    final packages = context.read<PackagesCubit>();
    final catalog = context.read<BookCatalogBloc>();
    final store = context.read<StoreBloc>();
    final goals = context.read<GoalsCubit>();

    if (accountChanged) {
      library.add(const LibraryLoadRequested(reset: true));
      community.add(const CommunityLoadRequested(reset: true));
      exchanges.load(reset: true);
      packages.clear();
      notifications.add(const NotificationsLoadRequested());
      _libraryBooks = null;
    }
    final goalsLoaded =
        accountChanged ? goals.loadForUser(userId: user?.id) : goals.refresh();
    if (user == null) return;
    unawaited(goalsLoaded.then((_) => _askForReminders(user.id)));

    // Changes made offline must reach the server before it is read again.
    final sync = ServiceLocator.sync;
    if (sync.hasPendingChanges) {
      await sync.syncNow();
      library.add(const LibraryLoadRequested());
    }
    catalog.add(const BooksLoadRequested());
    store.add(const StoreLoadRequested());
    packages.load();
    FcmService.syncUser();
    if (!accountChanged) {
      library.add(const LibraryLoadRequested());
      community.add(const CommunityLoadRequested());
      exchanges.load();
      notifications.add(const NotificationsLoadRequested());
    }
  }

  /// Asks the server for reminders, except on a day the phone gives one itself:
  /// a book must not get two.
  Future<void> _askForReminders(String userId) async {
    if (!mounted) return;
    final today = DateUtils.dateOnly(DateTime.now());
    final goals = context.read<GoalsCubit>();
    final notifications = context.read<NotificationsBloc>();
    if (goals.state.bookDeadlines.containsValue(today) ||
        await ServiceLocator.reminders.hasOneToday(userId)) {
      return;
    }
    if (!mounted || context.read<AuthBloc>().state.user?.id != userId) return;
    notifications.add(const NotificationsLoadRequested(withReminders: true));
  }

  void _onLibraryChanged(LibraryState library) {
    if (library.status != AsyncStatus.success) return;
    final before = _libraryBooks;
    final books = {for (final entry in library.entries) entry.book.id};
    _libraryBooks = books;
    final changedHere = library.lastResult != null;
    // Until changes made offline are sent, the server can be behind.
    if (!changedHere && ServiceLocator.sync.hasPendingChanges) return;
    unawaited(context.read<GoalsCubit>().followLibrary(
      finished: {for (final entry in library.finished) entry.book.id},
      addedOrRemoved: changedHere && before != null
          ? before.difference(books).union(books.difference(before))
          : const {},
    ));
  }

  /// Keeps the reminders on the phone the same as the dates in My Goals.
  void _planReminders() {
    final auth = context.read<AuthBloc>().state;
    final user = auth.user;
    if (user == null) {
      if (auth.status == AsyncStatus.success) {
        unawaited(ServiceLocator.reminders.cancelAll());
      }
      return;
    }
    final goals = context.read<GoalsCubit>().state;
    final library = context.read<LibraryBloc>().state;
    final isLoaded = goals.userId == user.id &&
        (library.status == AsyncStatus.success || library.entries.isNotEmpty);
    if (!isLoaded || !ServiceLocator.isAuthenticated) return;
    final l10n = lookupAppLocalizations(context.read<LocaleCubit>().state);
    unawaited(ServiceLocator.reminders.plan(user.id, [
      for (final entry in goals.booksToFinish(library))
        if (goals.deadlineFor(entry.book.id) case final day?)
          (
            bookId: entry.book.id,
            day: day,
            text: l10n.finishDayReminder(entry.book.title),
          ),
    ]));
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<AuthBloc, AuthState>(
          listenWhen: (previous, current) =>
              previous.user?.id != current.user?.id,
          listener: (_, __) => _load(accountChanged: true),
        ),
        BlocListener<LibraryBloc, LibraryState>(
          listener: (_, library) => _onLibraryChanged(library),
        ),
        BlocListener<AuthBloc, AuthState>(
            listener: (_, __) => _planReminders()),
        BlocListener<LibraryBloc, LibraryState>(
          listener: (_, __) => _planReminders(),
        ),
        BlocListener<GoalsCubit, GoalsState>(
          listener: (_, __) => _planReminders(),
        ),
        BlocListener<LocaleCubit, Locale>(
            listener: (_, __) => _planReminders()),
      ],
      child: widget.child,
    );
  }
}
