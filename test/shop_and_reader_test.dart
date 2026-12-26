import 'package:bookhive_mvp/core/router/app_routes.dart';
import 'package:bookhive_mvp/core/widgets/book_progress.dart';
import 'package:bookhive_mvp/core/widgets/bookshelf.dart';
import 'package:bookhive_mvp/core/widgets/goal_shelf.dart';
import 'package:bookhive_mvp/core/widgets/hive_empty_state.dart';
import 'package:bookhive_mvp/core/widgets/paper.dart';
import 'package:bookhive_mvp/core/widgets/shop_front.dart';
import 'package:bookhive_mvp/features/discovery/presentation/screens/book_details_screen.dart';
import 'package:bookhive_mvp/features/store/presentation/screens/listing_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_app.dart';

FakeServer _server({bool hasListings = true}) => FakeServer({
      'profiles': [readerRow(me, 'Lina Noui')],
      'public_profiles': [
        readerRow(me, 'Lina Noui'),
        {...readerRow(nina, 'Nina Saadi'), 'bio': 'Books and mint tea.'},
      ],
      'books': [
        bookRow('dune', 'Dune', 'Frank Herbert'),
        bookRow('emma', 'Emma', 'Jane Austen'),
      ],
      'public_finished_books': [
        {'user_id': nina, 'book_id': 'emma', 'completed_at': '2026-02-01'},
      ],
      'marketplace_listings': [
        if (hasListings) ...[
          listingRow('sale', 'dune', seller: nina),
          listingRow('swap', 'emma', seller: nina, type: 'exchange'),
        ],
      ],
    });

void main() {
  group('Shop window', () {
    testWidgets('should open the listing of a tapped cover', (tester) async {
      await startApp(
        tester,
        _server(),
        route: AppRoutes.storefrontPath(nina),
      );

      final covers = find.descendant(
        of: find.byType(ShopFront),
        matching: find.byType(ShelfCover),
      );
      expect(covers, findsNWidgets(2));

      await tester.tap(covers.first);
      await settle(tester);

      expect(find.byType(ListingDetailsScreen), findsOneWidget);
    });

    testWidgets('should give way to a message in an empty shop',
        (tester) async {
      await startApp(
        tester,
        _server(hasListings: false),
        route: AppRoutes.storefrontPath(nina),
      );

      expect(find.byType(ShopFront), findsNothing);
      expect(find.byType(HiveEmptyState), findsOneWidget);
    });
  });

  testWidgets('A reader page should show the card and open a finished book',
      (tester) async {
    await startApp(tester, _server(), route: AppRoutes.userInfoPath(nina));

    final card = find.byType(ReaderCard);
    expect(
      find.descendant(of: card, matching: find.text('Nina Saadi')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('“Books and mint tea.”')),
      findsOneWidget,
    );

    final spine = find.byType(ShelfSpine);
    await tester.ensureVisible(spine);
    await settle(tester);
    await tester.tap(spine);
    await settle(tester);

    expect(find.byType(BookDetailsScreen), findsOneWidget);
  });

  group('GoalShelf', () {
    Future<void> show(WidgetTester tester, int completed, int target) =>
        tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: GoalShelf(completed: completed, target: target),
            ),
          ),
        );

    testWidgets('should draw places for books, also past the goal',
        (tester) async {
      await show(tester, 9, 6);

      expect(find.byType(BookProgress), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('should show a bar for a large goal and for no goal',
        (tester) async {
      await show(tester, 10, 40);
      expect(
        tester.widget<BookProgress>(find.byType(BookProgress)).value,
        0.25,
      );

      await show(tester, 3, 0);
      expect(tester.widget<BookProgress>(find.byType(BookProgress)).value, 0);
    });
  });
}
