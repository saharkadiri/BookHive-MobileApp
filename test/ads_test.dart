import 'package:bookhive_mvp/core/router/app_routes.dart';
import 'package:bookhive_mvp/core/widgets/book_cards.dart';
import 'package:bookhive_mvp/core/widgets/sort_menu.dart';
import 'package:bookhive_mvp/core/widgets/store_listing_card.dart';
import 'package:bookhive_mvp/features/ads/presentation/widgets/ad_card.dart';
import 'package:bookhive_mvp/features/premium/logic/packages_cubit.dart';
import 'package:flutter/material.dart' hide Row;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support/fake_app.dart';

Row _order(String package, {Duration ends = const Duration(days: 20)}) => {
      'id': 'order_$package',
      'package': package,
      'months': 1,
      'total_dzd': 500,
      'status': 'active',
      'starts_at': DateTime.now()
          .toUtc()
          .subtract(const Duration(days: 40))
          .toIso8601String(),
      'ends_at': DateTime.now().toUtc().add(ends).toIso8601String(),
      'created_at': '2026-01-01T10:00:00Z',
    };

Row _ad(
  String id, {
  String owner = nina,
  String status = 'live',
  bool isPaused = false,
}) =>
    {
      'id': id,
      'owner_id': owner,
      'title': 'Ad $id',
      'body': 'Come and read',
      'opens': 'listing',
      'listing_id': 'l1',
      'image_path': null,
      'until':
          DateTime.now().toUtc().add(const Duration(days: 9)).toIso8601String(),
      'book_title': 'Dune',
      'book_author': 'Frank Herbert',
      'status': status,
      'is_paused': isPaused,
    };

FakeServer _server({
  List<Row> orders = const [],
  List<Row>? ads = const [],
  List<Row>? mine = const [],
  int books = 8,
  int posts = 0,
  List<String> plusSellers = const [],
}) {
  final server = FakeServer({
    'books': [
      for (var i = 1; i <= books; i++) bookRow('b$i', 'Book $i', 'Writer $i'),
    ],
    'profiles': [readerRow(me, 'Lina Noui')],
    'public_profiles': [
      readerRow(me, 'Lina Noui'),
      readerRow(nina, 'Nina Patel'),
      readerRow(samir, 'Samir Amrani'),
    ],
    'marketplace_listings': [
      listingRow('l1', 'b1', seller: nina),
      listingRow('l7', 'b7', seller: samir),
      listingRow('mine', 'b2', seller: me),
    ],
    'seller_packages': [
      for (final seller in plusSellers)
        {'user_id': seller, 'is_boosted': true, 'is_advertiser': false},
    ],
    'package_orders': [...orders],
    'community_posts': [
      for (var i = 1; i <= posts; i++)
        {
          'id': 'p$i',
          'author_id': nina,
          'text': 'Post $i',
          'created_at': '2026-01-01T10:00:00Z',
        },
    ],
  });
  if (ads != null) server.functions['get_ads'] = () => ads;
  if (mine != null) server.functions['my_ads'] = () => mine;
  return server;
}

Future<void> _tab(WidgetTester tester, String route) async {
  GoRouter.of(tester.element(find.byType(Scaffold).first)).go(route);
  await settle(tester);
}

void _reopen(WidgetTester tester) {
  for (final state in [
    AppLifecycleState.resumed,
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

void _tall(WidgetTester tester) =>
    tester.view.physicalSize = const Size(412, 6000);

final _houseCards = find.byWidgetPredicate((widget) =>
    widget is Text &&
    (widget.data == 'Your ad here' || widget.data == 'Read without ads'));

List<String> _titlesOf<T extends Widget>(
  WidgetTester tester,
  String Function(T card) title,
) =>
    tester.widgetList<T>(find.byType(T)).map(title).toList();

void main() {
  testWidgets('The active ad package opens My Ads', (tester) async {
    await startApp(
      tester,
      _server(
        orders: [_order('advertising')],
        mine: [_ad('mine', owner: me)],
      ),
      route: AppRoutes.packages,
    );
    await scrollAndTap(tester, find.text('My ads'));

    expect(find.textContaining('ads live'), findsWidgets);
    expect(find.text('Ad mine'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('A free reader sees one ad on each page', (tester) async {
    await startApp(tester, _server(ads: [_ad('one'), _ad('two')], posts: 17));
    _tall(tester);
    await settle(tester);
    expect(find.byType(AdCard), findsOneWidget);
    expect(find.text('Sponsored'), findsOneWidget);
    expect(
      tester.getTopLeft(find.byType(AdCard)).dy,
      greaterThan(tester.getTopLeft(find.byType(BookCoverCard).at(3)).dy),
    );

    await _tab(tester, AppRoutes.store);
    expect(find.byType(AdCard), findsOneWidget);

    await _tab(tester, AppRoutes.discover);
    expect(find.byType(AdCard), findsOneWidget);
    final adTop = tester.getTopLeft(find.byType(AdCard)).dy;
    expect(adTop,
        greaterThan(tester.getTopLeft(find.byType(BookListCard).at(4)).dy));
    expect(
        adTop, lessThan(tester.getTopLeft(find.byType(BookListCard).at(5)).dy));

    await _tab(tester, AppRoutes.community);
    expect(
      _titlesOf<AdCard>(tester, (card) => card.ad.title)..sort(),
      ['Ad one', 'Ad two'],
    );
  });

  for (final package in ['basic', 'plus']) {
    testWidgets('Premium $package never sees an ad, not even while loading',
        (tester) async {
      final server = _server(orders: [_order(package)], ads: [_ad('one')]);
      var checks = 0;
      void check() {
        checks++;
        expect(find.byType(AdCard), findsNothing);
        expect(_houseCards, findsNothing);
      }

      await startApp(tester, server);
      _tall(tester);
      for (final route in [
        AppRoutes.home,
        AppRoutes.discover,
        AppRoutes.store,
        AppRoutes.community,
      ]) {
        GoRouter.of(tester.element(find.byType(Scaffold).first)).go(route);
        for (var i = 0; i < 8; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 5)),
          );
          await tester.pump(const Duration(milliseconds: 20));
          check();
        }
      }
      expect(checks, 32);
    });
  }

  testWidgets('The Advertising package does not remove ads', (tester) async {
    await startApp(
      tester,
      _server(orders: [_order('advertising')], ads: [_ad('one')]),
    );
    _tall(tester);
    await settle(tester);
    expect(find.byType(AdCard), findsOneWidget);
  });

  testWidgets('Without ads, only Home and Store show a BookHive card',
      (tester) async {
    await startApp(tester, _server(posts: 9));
    _tall(tester);
    await settle(tester);
    expect(_houseCards, findsOneWidget);
    await _tab(tester, AppRoutes.store);
    expect(_houseCards, findsOneWidget);
    await _tab(tester, AppRoutes.discover);
    expect(_houseCards, findsNothing);
    await _tab(tester, AppRoutes.community);
    expect(_houseCards, findsNothing);
    expect(find.byType(AdCard), findsNothing);
  });

  testWidgets('Before the database file is run, there are no ads',
      (tester) async {
    final server = _server(
      ads: null,
      mine: null,
      orders: [_order('advertising')],
    );
    await startApp(tester, server);
    _tall(tester);
    await settle(tester);
    expect(find.byType(BookCoverCard), findsWidgets);
    expect(_houseCards, findsNothing);
    expect(find.byType(AdCard), findsNothing);

    await openPage(tester, AppRoutes.packages);
    expect(find.text('My ads'), findsOneWidget);
    await openPage(tester, AppRoutes.myAds);
    expect(
      find.text('This is not available yet. Try again later.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Ads disappear when the app reloads offline', (tester) async {
    final server = _server(ads: [_ad('one')]);
    await startApp(tester, server);
    _tall(tester);
    await settle(tester);
    expect(find.byType(AdCard), findsOneWidget);
    server.isOffline = true;
    await tester.runAsync(() async => _reopen(tester));
    await settle(tester);
    expect(find.byType(AdCard), findsNothing);
    expect(_houseCards, findsNothing);
  });

  testWidgets('An activation is noticed when the app is reopened',
      (tester) async {
    final server = _server(ads: [_ad('one')]);
    await startApp(tester, server);
    _tall(tester);
    await settle(tester);
    expect(find.byType(AdCard), findsOneWidget);
    server.rows('package_orders').add(_order('basic'));
    await tester.runAsync(() async => _reopen(tester));
    await settle(tester);
    expect(find.byType(AdCard), findsNothing);
  });

  testWidgets('Ads return when Premium ends while the app is open',
      (tester) async {
    await startApp(
      tester,
      _server(
        orders: [_order('basic', ends: const Duration(seconds: 3))],
        ads: [_ad('one')],
      ),
    );
    _tall(tester);
    await settle(tester);
    expect(find.byType(AdCard), findsNothing);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 4)),
    );
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
    expect(find.byType(AdCard), findsOneWidget);
  });

  testWidgets('A reported ad is hidden and the report is sent', (tester) async {
    final server = _server(ads: [_ad('one')]);
    await startApp(tester, server);
    await _tab(tester, AppRoutes.store);
    await tester.tap(find.byTooltip('Ad options'));
    await settle(tester);
    await tester.tap(find.text('Report ad'));
    await settle(tester);
    await tester.tap(find.text('Fake or misleading'));
    await settle(tester);
    expect(server.rows('ad_reports').single['ad_id'], 'one');
    expect(find.byType(AdCard), findsNothing);
  });

  testWidgets('An ad opens its listing', (tester) async {
    await startApp(tester, _server(ads: [_ad('one')]));
    await _tab(tester, AppRoutes.store);
    await tester.tap(find.text('See the book'));
    await settle(tester);
    expect(find.text('Listing not found'), findsNothing);
    expect(find.text('Book 1'), findsWidgets);
  });

  testWidgets('My ads without a package explains it and keeps old ads',
      (tester) async {
    await startApp(
      tester,
      _server(
        orders: [_order('advertising', ends: const Duration(days: -1))],
        mine: [_ad('old', owner: me, status: 'ended')],
      ),
    );
    _tall(tester);
    await openPage(tester, AppRoutes.myAds);
    expect(find.text('Advertise on BookHive'), findsOneWidget);
    expect(find.text('Create an ad'), findsNothing);
    expect(find.textContaining('Package ended'), findsOneWidget);
    await tester.tap(find.byTooltip('Ad options'));
    await settle(tester);
    expect(find.text('Edit'), findsNothing);
    expect(find.text('Delete'), findsOneWidget);
  });

  testWidgets('My ads shows every status and stops at 3', (tester) async {
    await startApp(
      tester,
      _server(orders: [
        _order('advertising')
      ], mine: [
        _ad('a', owner: me),
        _ad('b', owner: me),
        _ad('c', owner: me, status: 'unavailable'),
        _ad('d', owner: me, status: 'paused', isPaused: true),
        _ad('e', owner: me, status: 'blocked'),
      ]),
    );
    _tall(tester);
    await openPage(tester, AppRoutes.myAds);
    expect(find.text('2 of 3 ads live'), findsOneWidget);
    for (final status in ['Book not available', 'Paused', 'Blocked']) {
      expect(find.textContaining(status), findsOneWidget);
    }
    await tester.tap(find.text('Create an ad'));
    await settle(tester);
    expect(find.text('Preview'), findsNothing);
  });

  testWidgets('An ad is previewed, published, paused and deleted',
      (tester) async {
    final mine = <Row>[];
    final server = _server(orders: [_order('advertising')], mine: mine);
    await startApp(tester, server);
    _tall(tester);
    await openPage(tester, AppRoutes.createAd);

    await tester.tap(find.text('Publish ad'));
    await settle(tester);
    expect(server.rows('ads'), isEmpty);

    await tester.enterText(find.byType(TextFormField).at(0), 'x' * 80);
    await tester.enterText(find.byType(TextFormField).at(1), 'A good read');
    await tester.pump();
    expect(
      find.descendant(
        of: find.byType(AdCard),
        matching: find.text('A good read'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await settle(tester);
    expect(find.textContaining('Book 1'), findsNothing);
    await tester.tap(find.textContaining('Book 2').last);
    await settle(tester);
    await tester.tap(find.text('Publish ad'));
    await settle(tester);
    final saved = server.rows('ads').single;
    expect(saved['title'], 'x' * 60);
    expect(saved['listing_id'], 'mine');
    expect(saved.containsKey('is_blocked'), isFalse);
    expect(saved.containsKey('owner_id'), isFalse);

    mine.add(_ad(saved['id'] as String, owner: me));
    await openPage(tester, AppRoutes.myAds);
    await tester.tap(find.byTooltip('Ad options').last);
    await settle(tester);
    await tester.tap(find.text('Pause'));
    await settle(tester);
    expect(saved['is_paused'], isTrue);
    await tester.tap(find.byTooltip('Ad options').last);
    await settle(tester);
    await tester.tap(find.text('Delete'));
    await settle(tester);
    expect(server.rows('ads'), hasLength(1));
    await tester.tap(find.text('Delete ad'));
    await settle(tester);
    expect(server.rows('ads'), isEmpty);
  });

  testWidgets('A store ad needs a photo', (tester) async {
    final server = _server(orders: [_order('advertising')]);
    await startApp(tester, server);
    _tall(tester);
    await openPage(tester, AppRoutes.createAd);
    await tester.tap(find.text('My store'));
    await tester.enterText(find.byType(TextFormField).at(0), 'My shop');
    await tester.enterText(find.byType(TextFormField).at(1), 'Visit me');
    await tester.tap(find.text('Publish ad'));
    await settle(tester);
    expect(server.rows('ads'), isEmpty);
    expect(find.text('Add a photo to advertise your store.'), findsNWidgets(2));
  });

  testWidgets('Books of Plus sellers come first and are labelled',
      (tester) async {
    await startApp(tester, _server(plusSellers: [samir]));
    _tall(tester);
    await settle(tester);
    expect(
      _titlesOf<BookCoverCard>(tester, (card) => card.book.title).first,
      'Book 7',
    );
    await _tab(tester, AppRoutes.store);
    expect(
      _titlesOf<StoreListingCard>(tester, (card) => card.listing.title).first,
      'Book 7',
    );
    expect(find.textContaining('Featured'), findsOneWidget);

    await _tab(tester, AppRoutes.discover);
    List<String> found() =>
        _titlesOf<BookListCard>(tester, (card) => card.book.title);
    expect(found().first, 'Book 7');
    await tester.tap(find.byType(SortMenu));
    await settle(tester);
    await tester.tap(find.text('Name').last);
    await settle(tester);
    expect(found().first, 'Book 1');

    await openPage(tester, AppRoutes.bookDetailsPath('b7'));
    await tester.tap(find.text('Sellers (1)'));
    await settle(tester);
    expect(
      find.descendant(
        of: find.byType(SellerRowCard),
        matching: find.textContaining('Featured'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('The Packages page says what each package does now',
      (tester) async {
    final server = _server(
      orders: [_order('plus'), _order('advertising')],
      mine: [_ad('a', owner: me)],
    );
    await startApp(tester, server);
    _tall(tester);
    await openPage(tester, AppRoutes.packages);
    expect(
      find.text('Ads are off and your books are featured.'),
      findsOneWidget,
    );
    expect(find.text('View My Store'), findsOneWidget);
    expect(find.text('1 of 3 ads live'), findsOneWidget);
    expect(find.textContaining('Active until'), findsNWidgets(2));
    await tester.tap(find.text('My ads'));
    await settle(tester);
    expect(find.text('Create an ad'), findsOneWidget);
  });

  testWidgets('A renewed package shows the last end date', (tester) async {
    final next = _order('basic', ends: const Duration(days: 50))
      ..['id'] = 'renewal'
      ..['starts_at'] = DateTime.now()
          .toUtc()
          .add(const Duration(days: 20))
          .toIso8601String();
    await startApp(tester, _server(orders: [next, _order('basic')]));
    final packages =
        tester.element(find.byType(Scaffold).first).read<PackagesCubit>().state;
    final until = packages.activeUntil(packages.orders.first.package)!;
    expect(until.difference(DateTime.now()).inDays, 49);
  });

  for (final language in ['ar', 'fr']) {
    testWidgets('The ads pages fit in $language with large text, dark mode',
        (tester) async {
      await startApp(
        tester,
        _server(
          orders: [_order('advertising')],
          ads: [_ad('one')],
          mine: [_ad('a', owner: me), _ad('b', owner: me, status: 'ended')],
          plusSellers: [nina],
        ),
        language: language,
        dark: true,
      );
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      _tall(tester);
      await _tab(tester, AppRoutes.store);
      await openPage(tester, AppRoutes.packages);
      await openPage(tester, AppRoutes.myAds);
      await openPage(tester, AppRoutes.createAd);
      expect(find.byType(AdCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
