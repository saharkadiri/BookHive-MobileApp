import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bookhive_mvp/app.dart';
import 'package:bookhive_mvp/core/bloc/sync_cubit.dart';
import 'package:bookhive_mvp/core/database/db_helper.dart';
import 'package:bookhive_mvp/core/localization/locale_cubit.dart';
import 'package:bookhive_mvp/core/models/book_model.dart';
import 'package:bookhive_mvp/core/models/listing_model.dart';
import 'package:bookhive_mvp/core/models/notification_model.dart';
import 'package:bookhive_mvp/core/models/return_result.dart';
import 'package:bookhive_mvp/core/router/app_routes.dart';
import 'package:bookhive_mvp/core/services/service_locator.dart';
import 'package:bookhive_mvp/core/theme/theme_cubit.dart';
import 'package:bookhive_mvp/core/widgets/hive_chip.dart';
import 'package:bookhive_mvp/core/widgets/hive_empty_state.dart';
import 'package:bookhive_mvp/core/widgets/confirmation_dialog.dart';
import 'package:bookhive_mvp/core/widgets/progress_button.dart';
import 'package:bookhive_mvp/core/widgets/store_listing_card.dart';
import 'package:bookhive_mvp/features/auth/logic/auth_bloc.dart';
import 'package:bookhive_mvp/features/community/logic/community_bloc.dart';
import 'package:bookhive_mvp/features/discovery/logic/book_catalog_bloc.dart';
import 'package:bookhive_mvp/features/discovery/presentation/screens/discover_filters_screen.dart';
import 'package:bookhive_mvp/features/library/logic/library_bloc.dart';
import 'package:bookhive_mvp/features/notifications/data/notification_repository.dart';
import 'package:bookhive_mvp/features/notifications/logic/notifications_bloc.dart';
import 'package:bookhive_mvp/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:bookhive_mvp/features/profile/logic/goals_cubit.dart';
import 'package:bookhive_mvp/features/profile/presentation/screens/my_goals_screen.dart';
import 'package:bookhive_mvp/features/profile/presentation/screens/profile_screen.dart';
import 'package:bookhive_mvp/features/profile/presentation/screens/your_posts_screen.dart';
import 'package:bookhive_mvp/features/store/logic/store_bloc.dart';
import 'package:bookhive_mvp/features/store/presentation/screens/add_listing_screen.dart';
import 'package:bookhive_mvp/features/store/presentation/screens/my_store_screen.dart';
import 'package:bookhive_mvp/l10n/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Widget _localizedApp(
    {required Widget home, Locale locale = const Locale('en')}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: home,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await ServiceLocator.setup();
  });

  test('ReturnResult creates success and error payloads cleanly', () {
    const ok = ReturnResult<int>.ok(message: 'Saved', data: 42);
    const err = ReturnResult<int>.error('Failed');

    expect(ok.success, isTrue);
    expect(ok.message, 'Saved');
    expect(ok.data, 42);

    expect(err.success, isFalse);
    expect(err.message, 'Failed');
    expect(err.data, isNull);
  });

  test('Local database starts without sample content', () {
    final db = DbHelper.instance;

    expect(db.readers, isEmpty);
    expect(db.books, isEmpty);
    expect(db.libraryEntries, isEmpty);
    expect(db.listings, isEmpty);
    expect(db.posts, isEmpty);
    expect(db.notifications, isEmpty);
  });

  test('LocaleCubit switches between en, fr, and ar', () async {
    SharedPreferences.setMockInitialValues({});
    final cubit = LocaleCubit();
    expect(cubit.state.languageCode, 'en');

    await cubit.setLocale(const Locale('fr'));
    expect(cubit.state.languageCode, 'fr');

    await cubit.setLocale(const Locale('ar'));
    expect(cubit.state.languageCode, 'ar');
    await cubit.close();
  });

  testWidgets('BookHiveApp renders Welcome screen in English by default',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const BookHiveApp());
    await tester.pumpAndSettle();

    expect(find.text('Create an account'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
  });

  testWidgets('BookHiveApp renders Arabic RTL when locale is ar',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'bookhive_locale_code': 'ar'});
    await tester.pumpWidget(const BookHiveApp());
    await tester.pumpAndSettle();

    expect(find.text('إنشاء حساب'), findsOneWidget);
    expect(find.text('تسجيل الدخول'), findsOneWidget);
  });

  testWidgets('MyProgressButton disables and shows spinner during async work',
      (WidgetTester tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _localizedApp(
        home: Scaffold(
          body: MyProgressButton(
            label: 'Save',
            onPressedAsync: () async {
              calls++;
              await Future<void>.delayed(const Duration(milliseconds: 80));
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.text('Save'), findsOneWidget);
  });

  testWidgets('MyConfirmationDialog returns true when confirmed',
      (WidgetTester tester) async {
    bool? confirmed;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                confirmed = await MyConfirmationDialog.show(
                  context,
                  title: 'Delete item?',
                  message: 'Are you sure?',
                  confirmLabel: 'Delete',
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Delete item?'), findsOneWidget);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(confirmed, isTrue);
  });

  test('GoalsCubit saves and restores targets and deadlines locally', () async {
    SharedPreferences.setMockInitialValues({});
    final cubit = GoalsCubit();
    await cubit.loadForUser(userId: 'u_test');
    await cubit.setYearlyTarget(18);
    await cubit.setMonthlyTarget(3);
    await cubit.setBookDeadline('book_1', DateTime(2026, 11, 20));
    await cubit.close();

    final reloaded = GoalsCubit();
    await reloaded.loadForUser(userId: 'u_test');
    expect(reloaded.state.yearlyTarget, 18);
    expect(reloaded.state.monthlyTarget, 3);
    expect(reloaded.state.deadlineFor('book_1'), DateTime(2026, 11, 20));

    await reloaded.removeBookDeadline('book_1');
    expect(reloaded.state.deadlineFor('book_1'), isNull);
    await reloaded.close();
  });

  test('StoreState deduplicates listings across browse, user, and book sellers',
      () {
    const duplicateExchange = StoreListingModel(
      id: 'lst_1',
      bookId: 'b_1',
      title: 'Test Book',
      author: 'Author A',
      description: 'Copy',
      genre: 'Fiction',
      condition: 'Good',
      language: 'English',
      type: ListingType.exchange,
      sellerId: 'u_1',
      sellerName: 'Reader One',
      sellerUsername: 'Reader One',
      sellerCity: 'Algiers',
      sellerPhone: '0555000001',
      coverStartColor: Color(0xFFF6C619),
      coverEndColor: Color(0xFFD69F10),
    );
    const saleListing = StoreListingModel(
      id: 'lst_2',
      bookId: 'b_1',
      title: 'Test Book',
      author: 'Author A',
      description: 'Copy',
      genre: 'Fiction',
      condition: 'Like new',
      language: 'English',
      type: ListingType.sale,
      priceDa: 1200,
      sellerId: 'u_2',
      sellerName: 'Reader Two',
      sellerUsername: 'Reader Two',
      sellerCity: 'Oran',
      sellerPhone: '0555000002',
      coverStartColor: Color(0xFFF6C619),
      coverEndColor: Color(0xFFD69F10),
    );
    const state = StoreState(
      listings: [
        duplicateExchange,
        duplicateExchange,
        saleListing,
        saleListing
      ],
    );

    expect(state.browseListings.length, 2);
    expect(state.listingsForUser('u_1').length, 1);
    expect(state.sellersForBook('b_1').length, 1);
  });

  testWidgets(
      'SellerRowCard hides Contact seller when phone empty or own listing',
      (WidgetTester tester) async {
    const noPhoneSale = StoreListingModel(
      id: 'l_no_phone',
      bookId: 'b_1',
      title: 'Book',
      author: 'Author',
      description: '',
      genre: 'Fiction',
      condition: 'Good',
      language: 'English',
      type: ListingType.sale,
      priceDa: 1000,
      sellerId: 'u_other',
      sellerName: 'Seller A',
      sellerUsername: 'Seller A',
      sellerCity: 'Algiers',
      sellerPhone: '',
      coverStartColor: Color(0xFFF6C619),
      coverEndColor: Color(0xFFD69F10),
    );
    const withPhoneSale = StoreListingModel(
      id: 'l_with_phone',
      bookId: 'b_1',
      title: 'Book',
      author: 'Author',
      description: '',
      genre: 'Fiction',
      condition: 'Good',
      language: 'English',
      type: ListingType.sale,
      priceDa: 1000,
      sellerId: 'u_other',
      sellerName: 'Seller B',
      sellerUsername: 'Seller B',
      sellerCity: 'Algiers',
      sellerPhone: '0555123456',
      coverStartColor: Color(0xFFF6C619),
      coverEndColor: Color(0xFFD69F10),
    );

    await tester.pumpWidget(
      _localizedApp(
        home: Scaffold(
          body: Column(
            children: [
              SellerRowCard(
                listing: noPhoneSale,
                onContactTap: () {},
                onBuyTap: () {},
              ),
              SellerRowCard(
                listing: withPhoneSale,
                isOwnListing: true,
                onContactTap: () {},
                onBuyTap: () {},
              ),
              SellerRowCard(
                listing: withPhoneSale,
                isOwnListing: false,
                onContactTap: () {},
                onBuyTap: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Contact seller'), findsOneWidget);
    expect(find.text('Manage listing'), findsOneWidget);
    expect(find.text('Buy book'), findsNWidgets(2));
  });

  testWidgets('My Store empty variants omit Back to My Store button',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      _localizedApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                HiveEmptyState.variant(
                  HiveEmptyVariant.noExchangeListings,
                  onPrimaryTap: () {},
                  onSecondaryTap: () {},
                ),
                HiveEmptyState.variant(
                  HiveEmptyVariant.noSaleListings,
                  onPrimaryTap: () {},
                  onSecondaryTap: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Back to My Store'), findsNothing);
    expect(find.text('Add an Exchange Proposal'), findsOneWidget);
    expect(find.text('Add a Book for Sale'), findsOneWidget);
  });

  testWidgets('DiscoverFiltersScreen omits Read/Readed and filters catalog',
      (WidgetTester tester) async {
    const books = [
      BookModel(
        id: 'b_satire',
        title: 'Satire Tale',
        author: 'Author X',
        description: 'Desc',
        genre: 'Satire',
        language: 'English',
        year: 2023,
        pages: 300,
        averageRating: 4.5,
        ratingCount: 10,
        lowestPriceDa: 1500,
        coverStartColor: Color(0xFFF6C619),
        coverEndColor: Color(0xFFD69F10),
      ),
      BookModel(
        id: 'b_fantasy',
        title: 'Fantasy Quest',
        author: 'Author Y',
        description: 'Desc',
        genre: 'Fantasy',
        language: 'French',
        year: 2022,
        pages: 250,
        averageRating: 3.5,
        ratingCount: 4,
        coverStartColor: Color(0xFF28594B),
        coverEndColor: Color(0xFF1A3A31),
      ),
    ];

    const state = BookCatalogState(
      books: books,
      filterGenre: 'Satire',
      filterLanguage: 'English',
      filterMinRating: 4.0,
      filterForSaleOnly: true,
    );
    expect(state.discoverResults.map((b) => b.id).toList(), ['b_satire']);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => BookCatalogBloc(ServiceLocator.books)),
          BlocProvider(create: (_) => AuthBloc(ServiceLocator.auth)),
          BlocProvider(
            create: (_) => NotificationsBloc(ServiceLocator.notifications),
          ),
          BlocProvider(create: (_) => ThemeCubit()),
        ],
        child: _localizedApp(home: const DiscoverFiltersScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Read'), findsNothing);
    expect(find.text('Readed'), findsNothing);
    expect(find.text('For sale only'), findsOneWidget);
  });

  testWidgets(
      'MyGoalsScreen renders yearly/monthly steppers and updates target',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final goalsCubit = GoalsCubit();

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: goalsCubit),
          BlocProvider(create: (_) => LibraryBloc(ServiceLocator.library)),
          BlocProvider(create: (_) => AuthBloc(ServiceLocator.auth)),
          BlocProvider(
            create: (_) => NotificationsBloc(ServiceLocator.notifications),
          ),
          BlocProvider(create: (_) => ThemeCubit()),
        ],
        child: _localizedApp(home: const MyGoalsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('My Goals'), findsOneWidget);
    expect(find.text('This year'), findsOneWidget);
    expect(find.text('This month'), findsOneWidget);
    expect(find.text('Finish a book by...'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pump();
    expect(goalsCubit.state.yearlyTarget, 1);

    await tester.pumpWidget(const SizedBox.shrink());
    await goalsCubit.close();
  });

  testWidgets('AddListingScreen renders book languages as HiveChip buttons',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => AuthBloc(ServiceLocator.auth)),
          BlocProvider(create: (_) => BookCatalogBloc(ServiceLocator.books)),
          BlocProvider(create: (_) => StoreBloc(ServiceLocator.store)),
          BlocProvider(
            create: (_) => NotificationsBloc(ServiceLocator.notifications),
          ),
          BlocProvider(create: (_) => ThemeCubit()),
        ],
        child: const MaterialApp(
          home: AddListingScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Book language *'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.widgetWithText(HiveChip, 'English'), findsOneWidget);
    expect(find.widgetWithText(HiveChip, 'French'), findsOneWidget);
    expect(find.widgetWithText(HiveChip, 'Arabic'), findsOneWidget);
  });

  testWidgets(
      'ProfileScreen shows Settings icon in AppBar and opens sheet without overflow',
      (WidgetTester tester) async {
    final localeCubit = LocaleCubit();
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => AuthBloc(ServiceLocator.auth)),
          BlocProvider(create: (_) => LibraryBloc(ServiceLocator.library)),
          BlocProvider(create: (_) => StoreBloc(ServiceLocator.store)),
          BlocProvider(create: (_) => CommunityBloc(ServiceLocator.community)),
          BlocProvider(
            create: (_) => NotificationsBloc(ServiceLocator.notifications),
          ),
          BlocProvider(create: (_) => GoalsCubit()),
          BlocProvider(create: (_) => ThemeCubit()),
          BlocProvider.value(value: localeCubit),
          BlocProvider(create: (_) => SyncCubit(ServiceLocator.sync)),
        ],
        child: BlocBuilder<LocaleCubit, Locale>(
          builder: (_, locale) => MaterialApp(
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const ProfileScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Add Image'), findsNothing);
    expect(find.text('Change Image'), findsNothing);
    expect(find.byIcon(Icons.add_a_photo_outlined), findsOneWidget);
    expect(find.byIcon(Icons.settings_outlined), findsOneWidget);

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Français'), findsOneWidget);
    await tester.tap(find.text('Français'));
    await tester.pumpAndSettle();
    expect(localeCubit.state.languageCode, 'fr');

    await tester.pumpWidget(const SizedBox.shrink());
    await localeCubit.close();
  });

  testWidgets('MyStoreScreen omits Settings icon and notifies about exchanges',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => AuthBloc(ServiceLocator.auth)),
          BlocProvider(create: (_) => StoreBloc(ServiceLocator.store)),
          BlocProvider(
            create: (_) => NotificationsBloc(ServiceLocator.notifications),
          ),
          BlocProvider(create: (_) => ThemeCubit()),
        ],
        child: _localizedApp(home: const MyStoreScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.settings_outlined), findsNothing);
    await tester.tap(find.text('Add an Exchange Proposal'));
    await tester.pumpAndSettle();

    expect(
      find.text('This feature is coming in a future update.'),
      findsOneWidget,
    );
  });

  testWidgets('Tapping postLiked notification navigates to YourPostsScreen',
      (WidgetTester tester) async {
    final repo = _FakePostLikedNotificationRepo();
    final router = GoRouter(
      initialLocation: AppRoutes.notifications,
      routes: [
        GoRoute(
          path: AppRoutes.notifications,
          builder: (_, __) => const NotificationsScreen(),
        ),
        GoRoute(
          path: AppRoutes.yourPosts,
          builder: (_, __) => const YourPostsScreen(),
        ),
      ],
    );

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => AuthBloc(ServiceLocator.auth)),
          BlocProvider(create: (_) => CommunityBloc(ServiceLocator.community)),
          BlocProvider(create: (_) => NotificationsBloc(repo)),
          BlocProvider(create: (_) => ThemeCubit()),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Nina', findRichText: true), findsOneWidget);
    await tester.tap(find.textContaining('Nina', findRichText: true));
    await tester.pumpAndSettle();

    expect(find.text('Your posts'), findsOneWidget);
  });
}

class _FakePostLikedNotificationRepo extends NotificationRepository {
  _FakePostLikedNotificationRepo()
      : super(DbHelper.instance, sl<SupabaseClient>());

  final List<NotificationModel> _items = const [
    NotificationModel(
      id: 'n_post_like_1',
      type: NotificationType.postLiked,
      groupLabel: 'TODAY',
      actorInitials: 'NA',
      actorName: 'Nina',
      bodyPrefix: ' liked your post',
      targetPostId: 'p_1',
    ),
  ];

  @override
  Future<List<NotificationModel>> fetchNotifications() async => _items;

  @override
  Future<List<NotificationModel>> markAsRead(String id) async =>
      _items.map((e) => e.id == id ? e.copyWith(isRead: true) : e).toList();
}
