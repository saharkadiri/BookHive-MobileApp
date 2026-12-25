import 'package:bookhive_mvp/core/router/app_routes.dart';
import 'package:bookhive_mvp/core/widgets/sort_menu.dart';
import 'package:bookhive_mvp/core/widgets/store_listing_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_app.dart';

FakeServer _server({bool hasListings = true}) => FakeServer({
      'profiles': [
        {...readerRow(me, 'Lina Noui'), 'phone': '0555445566'},
      ],
      'public_profiles': [
        readerRow(me, 'Lina Noui'),
        readerRow(nina, 'Nina Patel'),
      ],
      'books': [
        bookRow('dune', 'Dune', 'Frank Herbert'),
        bookRow('emma', 'Emma', 'Jane Austen'),
      ],
      'marketplace_listings': [
        if (hasListings) ...[
          listingRow('sale', 'dune', seller: me),
          listingRow('swap', 'emma', seller: me, type: 'exchange'),
        ],
        listingRow('hers', 'emma', seller: nina),
      ],
      'marketplace_seller_contacts': [
        {'listing_id': 'hers', 'phone': '0555112233'},
      ],
    });

void main() {
  testWidgets('My Store should edit and delete from the card menu',
      (tester) async {
    final server = _server();
    await startApp(tester, server, route: AppRoutes.myStore);
    expect(find.text('Exchange proposals'), findsOneWidget);
    expect(find.textContaining('@lina.noui'), findsNothing);
    expect(find.text('Manage listing'), findsNothing);

    double top(Finder finder) => tester.getTopLeft(finder).dy;
    final cards = find.byType(StoreListingCard);
    final sorts = find.byType(SortMenu);
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await settle(tester);
    expect(top(cards.first), lessThan(top(find.text('Books for exchange'))));
    expect(
      tester.getCenter(sorts.last).dy,
      closeTo(tester.getCenter(find.text('Books for exchange')).dy, 6),
    );

    final menu = find.byIcon(Icons.more_vert_rounded).first;
    expect(tester.getTopRight(menu).dx, greaterThan(350));
    await scrollAndTap(tester, menu);
    await tester.tap(find.text('Edit'));
    await settle(tester);
    expect(find.text('Listing information'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded).last);
    await settle(tester);

    await scrollAndTap(tester, menu);
    await tester.tap(find.text('Delete'));
    await settle(tester);
    expect(find.text('Remove listing?'), findsOneWidget);
    expect(server.rows('marketplace_listings'), hasLength(3));
    await tester.tap(find.text('Remove listing'));
    await settle(tester);
    expect(
      server.rows('marketplace_listings').map((row) => row['id']),
      ['swap', 'hers'],
    );
    await tester.scrollUntilVisible(
      find.text('Reviews about me'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
  });

  testWidgets('An empty My Store should still open the exchange proposals',
      (tester) async {
    await startApp(
      tester,
      _server(hasListings: false),
      route: AppRoutes.myStore,
    );
    await scrollAndTap(tester, find.text('Exchange proposals'));
    expect(find.text('Browse exchange books'), findsNothing);
    expect(find.text('Add an Exchange Proposal'), findsNothing);
  });

  testWidgets('A public profile should add reviews next to the feedback title',
      (tester) async {
    await startApp(tester, _server(), route: AppRoutes.userInfoPath(nina));
    expect(find.text('Contact seller'), findsNothing);
    expect(find.text('Leave a review'), findsNothing);
    await scrollAndTap(tester, find.byTooltip('Leave a review'));
    expect(find.byType(BottomSheet), findsOneWidget);
  });

  testWidgets('My own public profile should not offer a review',
      (tester) async {
    await startApp(tester, _server(), route: AppRoutes.userInfoPath(me));
    expect(find.text('Recent feedback'), findsOneWidget);
    expect(find.byTooltip('Leave a review'), findsNothing);
  });

  testWidgets('My profile should keep the phone and email out of sight',
      (tester) async {
    await startApp(tester, _server());
    await tester.tap(find.text('Profile'));
    await settle(tester);
    expect(find.text('Algiers'), findsOneWidget);
    expect(find.textContaining('lina@example.com'), findsNothing);
    expect(find.textContaining('0555'), findsNothing);
    await tester.tap(find.text('Edit profile'));
    await settle(tester);
    expect(find.text('0555445566'), findsOneWidget);
  });
}
