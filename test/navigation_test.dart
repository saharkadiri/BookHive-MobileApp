import 'package:bookhive_mvp/core/router/app_routes.dart';
import 'package:bookhive_mvp/core/widgets/post_card.dart';
import 'package:bookhive_mvp/features/auth/presentation/screens/welcome_screen.dart';
import 'package:bookhive_mvp/features/community/presentation/screens/post_details_screen.dart';
import 'package:bookhive_mvp/features/discovery/presentation/screens/book_details_screen.dart';
import 'package:bookhive_mvp/features/home/presentation/screens/home_screen.dart';
import 'package:bookhive_mvp/features/store/presentation/screens/add_listing_screen.dart';
import 'package:bookhive_mvp/features/store/presentation/screens/my_store_screen.dart';
import 'package:bookhive_mvp/features/store/presentation/screens/propose_exchange_screen.dart';
import 'package:bookhive_mvp/features/store/presentation/screens/store_browse_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_app.dart';

const _post = 'c0000000-0000-0000-0000-000000000001';
const _link = 'https://bookhive-9333c.web.app/post/$_post';

FakeServer _server() => FakeServer({
      'profiles': [
        {...readerRow(me, 'Lina Noui'), 'phone': '0551234567'},
      ],
      'public_profiles': [
        readerRow(me, 'Lina Noui'),
        readerRow(nina, 'Nina Saadi'),
      ],
      'books': [
        bookRow('dune', 'Dune', 'Frank Herbert'),
        bookRow('emma', 'Emma', 'Jane Austen'),
      ],
      'library_entries': [
        shelfRow(bookRow('dune', 'Dune', 'Frank Herbert'), 'completed'),
      ],
      'marketplace_listings': [
        listingRow('swap', 'emma', seller: nina, type: 'exchange'),
      ],
      'community_posts': [
        {
          'id': _post,
          'author_id': nina,
          'text': 'Tea and a good book',
          'created_at': '2026-01-01T10:00:00Z',
        },
      ],
    });

late List<MethodCall> _platformCalls;

int get _exits =>
    _platformCalls.where((c) => c.method == 'SystemNavigator.pop').length;

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await settle(tester);
}

Future<void> _openLink(WidgetTester tester, String link) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/navigation',
    const JSONMethodCodec().encodeMethodCall(
      MethodCall('pushRouteInformation', {'location': link, 'state': null}),
    ),
    (_) {},
  );
  await settle(tester);
}

void main() {
  setUp(() {
    _platformCalls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      _platformCalls.add(call);
      return null;
    });
  });

  group('The back button', () {
    for (final tab in ['Search', 'Store', 'Community', 'Profile']) {
      testWidgets('should go from $tab to Home, then leave the app',
          (tester) async {
        await startApp(tester, _server());
        await tester.tap(find.text(tab).last);
        await settle(tester);
        expect(find.byType(HomeScreen).hitTestable(), findsNothing);

        await _back(tester);
        expect(find.byType(HomeScreen).hitTestable(), findsOneWidget);
        expect(_exits, 0);

        await _back(tester);
        expect(_exits, 1);
      });
    }

    testWidgets('should close an inner page one at a time', (tester) async {
      await startApp(tester, _server());
      await tester.tap(find.text('Community'));
      await settle(tester);
      await openPage(tester, AppRoutes.postDetailsPath(_post));
      await openPage(tester, AppRoutes.bookDetailsPath('dune'));

      await _back(tester);
      expect(find.byType(BookDetailsScreen), findsNothing);
      expect(find.byType(PostDetailsScreen), findsOneWidget);
      await _back(tester);
      expect(find.byType(PostDetailsScreen), findsNothing);
      expect(find.byType(PostCard).hitTestable(), findsWidgets);
      expect(_exits, 0);
    });

    testWidgets('should only close an open popup or menu', (tester) async {
      await startApp(tester, _server());
      await tester.tap(find.text('Community'));
      await settle(tester);

      await tester.tap(find.byIcon(Icons.more_horiz_rounded).first);
      await settle(tester);
      expect(find.text('Copy link'), findsOneWidget);
      await _back(tester);
      expect(find.text('Copy link'), findsNothing);
      expect(find.byType(PostCard).hitTestable(), findsWidgets);

      await tester.tap(find.byType(FloatingActionButton));
      await settle(tester);
      expect(find.byType(BottomSheet), findsOneWidget);
      await _back(tester);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(PostCard).hitTestable(), findsWidgets);
    });
  });

  testWidgets('Repeated account routes do not leave inactive widgets behind',
      (tester) async {
    await startApp(tester, _server());
    final routes = [
      (AppRoutes.myGoals, 'My Goals'),
      (AppRoutes.myLibrary, 'My Library'),
      (AppRoutes.myStore, 'My Store'),
      (AppRoutes.notifications, 'Notifications'),
      (AppRoutes.myAds, 'My ads'),
    ];

    for (var cycle = 0; cycle < 3; cycle++) {
      for (final (route, title) in routes) {
        await openPage(tester, route);
        expect(find.text(title), findsOneWidget, reason: route);
        expect(tester.takeException(), isNull, reason: route);
        await tester.pageBack();
        await settle(tester);
        expect(tester.takeException(), isNull, reason: 'back from $route');
      }
    }
  });

  testWidgets('An offer should lead back to the Store with a message',
      (tester) async {
    final server = _server();
    await startApp(tester, server);
    await tester.tap(find.text('Store'));
    await settle(tester);
    await openPage(tester, AppRoutes.listingDetailsPath('swap'));
    await openPage(tester, AppRoutes.proposeExchangePath('swap'));
    await scrollAndTap(tester, find.text('Send exchange proposal'));

    expect(server.rows('exchange_proposals'), hasLength(1));
    expect(find.text('Proposal sent'), findsWidgets);
    expect(find.byType(StoreBrowseScreen).hitTestable(), findsOneWidget);
    expect(find.byType(ProposeExchangeScreen), findsNothing);

    await _back(tester);
    expect(find.byType(HomeScreen).hitTestable(), findsOneWidget);
    expect(_exits, 0);
  });

  testWidgets('A book published for exchange should be in My Store',
      (tester) async {
    final server = _server();
    await startApp(tester, server);
    await tester.tap(find.text('Store'));
    await settle(tester);
    await openPage(tester, AppRoutes.myStore);
    await openPage(tester, AppRoutes.addExchangeListing);

    await tester.tap(find.text('Choose from the catalogue'));
    await settle(tester);
    await tester.tap(find.text('Dune').last);
    await settle(tester);
    Future<void> fill(String label, String text) async {
      final field = find.descendant(
        of: find.bySemanticsLabel(RegExp('^$label')),
        matching: find.byType(TextFormField),
      );
      await tester.scrollUntilVisible(field, 200,
          scrollable: find
              .descendant(
                of: find.byType(AddListingScreen),
                matching: find.byType(Scrollable),
              )
              .first);
      await tester.enterText(field, text);
      await tester.pump();
    }

    await fill('Description', 'As new.');
    await fill('What would you like', 'Any classic');
    await scrollAndTap(tester, find.text('Publish exchange proposal'));

    expect(server.rows('marketplace_listings'), hasLength(2));
    expect(find.text('Your book is published for exchange.'), findsWidgets);
    expect(find.byType(AddListingScreen), findsNothing);
    final store = find.byType(MyStoreScreen);
    expect(store.hitTestable(), findsOneWidget);
    expect(
      find.descendant(
        of: store,
        matching: find.text('Dune', skipOffstage: false),
      ),
      findsWidgets,
    );

    await _back(tester);
    expect(find.byType(AddListingScreen), findsNothing);
    expect(find.byType(StoreBrowseScreen).hitTestable(), findsOneWidget);
  });

  testWidgets('A new book should need its number of pages', (tester) async {
    final server = _server()..rows('books').clear();
    await startApp(tester, server, route: AppRoutes.addExchangeListing);
    await tester.tap(find.text('Choose from the catalogue'));
    await settle(tester);
    await scrollAndTap(tester, find.text('Type the details myself'));

    Future<void> submit(String pages) async {
      for (final (label, text) in [
        ('Book title', 'Persuasion'),
        ('Author', 'Jane Austen'),
        ('Number of pages', pages),
      ]) {
        final field = find.descendant(
          of: find.bySemanticsLabel(RegExp('^$label')),
          matching: find.byType(TextFormField),
        );
        await tester.ensureVisible(field.last);
        await tester.enterText(field.last, text);
      }
      final button = find.text('Add to the catalogue');
      await tester.ensureVisible(button);
      await settle(tester);
      await tester.tap(button);
      await settle(tester);
    }

    for (final pages in ['', '0', '99999']) {
      await submit(pages);
      expect(server.rows('books'), isEmpty, reason: 'pages: "$pages"');
    }
    await submit('249');
    expect(server.rows('books').single['pages'], 249);
  });

  group('A post link', () {
    testWidgets('should be copied as a web address', (tester) async {
      await startApp(tester, _server());
      await tester.tap(find.text('Community'));
      await settle(tester);
      await tester.tap(find.byIcon(Icons.more_horiz_rounded).first);
      await settle(tester);
      await tester.tap(find.text('Copy link'));
      await settle(tester);

      final copied = _platformCalls
          .lastWhere((call) => call.method == 'Clipboard.setData')
          .arguments as Map;
      expect(copied['text'], _link);
    });

    for (final link in [_link, 'com.example.bookhive://app/post/$_post']) {
      testWidgets('should open its post: $link', (tester) async {
        await startApp(tester, _server());
        await _openLink(tester, link);

        expect(find.byType(PostDetailsScreen), findsOneWidget);
        expect(find.textContaining('Tea and a good book'), findsWidgets);

        await _back(tester);
        expect(find.byType(HomeScreen).hitTestable(), findsOneWidget);
        expect(_exits, 0);
      });
    }

    testWidgets('should start the app on its post', (tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue = _link;
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await startApp(tester, _server());

      expect(find.textContaining('Tea and a good book'), findsWidgets);
    });

    testWidgets('should say when the post was deleted', (tester) async {
      final server = _server()..rows('community_posts').clear();
      await startApp(tester, server);
      await _openLink(tester, _link);

      expect(find.text('Post not found'), findsOneWidget);
    });

    testWidgets('should not call a post deleted without internet',
        (tester) async {
      final server = _server()..rows('community_posts').clear();
      await startApp(tester, server);
      server.isOffline = true;
      await _openLink(tester, _link);
      await wait(tester, 20);

      expect(find.text('Post not found'), findsNothing);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('should wait for the reader to log in', (tester) async {
      final server = _server()
        ..functions['token'] = (() => FakeServer.session());
      await startApp(tester, server, isSignedIn: false);
      await _openLink(tester, _link);
      expect(find.byType(WelcomeScreen), findsOneWidget);

      await openPage(tester, AppRoutes.login);
      await tester.enterText(find.byType(TextField).first, 'lina@example.com');
      await tester.enterText(find.byType(TextField).last, 'secret123');
      await tester.tap(find.text('Log in').last);
      await settle(tester);

      expect(find.byType(PostDetailsScreen), findsOneWidget);
      expect(find.textContaining('Tea and a good book'), findsWidgets);
      await _back(tester);
      expect(find.byType(HomeScreen).hitTestable(), findsOneWidget);
    });
  });
}
