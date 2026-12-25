import 'package:bookhive_mvp/core/models/book_model.dart';
import 'package:bookhive_mvp/core/models/user_model.dart';
import 'package:bookhive_mvp/core/router/app_routes.dart';
import 'package:bookhive_mvp/core/widgets/book_cards.dart';
import 'package:bookhive_mvp/core/widgets/hive_text_field.dart';
import 'package:bookhive_mvp/core/widgets/store_listing_card.dart';
import 'package:bookhive_mvp/features/discovery/logic/book_catalog_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_app.dart';

BookModel _book(
  String title,
  String author, {
  String genre = 'Fiction',
  List<String> tags = const [],
  String isbn = '',
  String description = '',
}) =>
    BookModel(
      id: title,
      title: title,
      author: author,
      description: description,
      genre: genre,
      tags: tags,
      isbn: isbn,
      year: 2020,
      pages: 300,
      averageRating: 0,
      ratingCount: 0,
      coverStartColor: Colors.amber,
      coverEndColor: Colors.brown,
    );

UserModel _reader(String name, double rating, int reviews) => UserModel(
      id: name,
      fullName: name,
      username: name,
      email: '',
      phone: '',
      sellerRating: rating,
      sellerReviewCount: reviews,
    );

FakeServer _server() => FakeServer({
      'profiles': [readerRow(me, 'Lina Noui')],
      'public_profiles': [
        readerRow(me, 'Lina Noui'),
        readerRow(nina, 'Nina Patel', rating: 3.5, reviews: 2),
        readerRow(samir, 'Samir Old', rating: 4.5, reviews: 1),
      ],
      'books': [
        bookRow('dune', 'Dune', 'Frank Herbert'),
        bookRow('emma', 'Emma', 'Jane Austen'),
      ],
      'book_reviews': [
        {
          'id': 'review',
          'book_id': 'dune',
          'author_id': nina,
          'rating': 4,
          'comment': '',
          'created_at': '2026-01-01T10:00:00Z',
        },
      ],
      'marketplace_listings': [listingRow('sale', 'dune', seller: nina)],
      'marketplace_seller_contacts': [
        {'listing_id': 'sale', 'phone': '0555112233'},
      ],
    });

void main() {
  group('BookCatalogState', () {
    final state = BookCatalogState(
      books: [
        _book('Dune', 'Frank Herbert', isbn: '978-0-441-17271-9'),
        _book(
          'Emma',
          'Jane Austen',
          genre: 'Romance',
          tags: ['classic'],
          description: 'Nothing about Dune.',
        ),
        _book('Austen Country', 'Sam Lee'),
        _book('1984', 'George Orwell', isbn: '080442957X'),
      ],
    );
    List<String> search(String query, [BookSearchField? field]) => state
        .copyWith(searchQuery: query, searchField: field)
        .discoverResults
        .map((book) => book.title)
        .toList();

    test('should match title, author and ISBN when searching all', () {
      expect(search('austen'), ['Emma', 'Austen Country']);
      expect(search('9780441172719'), ['Dune']);
      expect(search('978-0441'), ['Dune']);
      expect(search('  '), hasLength(4));
    });

    test('should never match description, genre or tags', () {
      for (final field in BookSearchField.values) {
        expect(search('romance', field), isEmpty);
        expect(search('classic', field), isEmpty);
        expect(search('nothing about', field), isEmpty);
      }
    });

    test('should only match the chosen field', () {
      expect(search('austen', BookSearchField.title), ['Austen Country']);
      expect(search('austen', BookSearchField.author), ['Emma']);
      expect(search('austen', BookSearchField.isbn), isEmpty);
      expect(search('1984', BookSearchField.title), ['1984']);
      expect(search('1984', BookSearchField.author), isEmpty);
      expect(search('0804 42957x', BookSearchField.isbn), ['1984']);
      expect(search('0441', BookSearchField.title), isEmpty);
    });

    test('should sort readers by rate, with readers without ratings last', () {
      final readers = BookCatalogState(
        readers: [
          _reader('None', 0, 0),
          _reader('Low', 1.5, 3),
          _reader('High', 4.8, 1),
          _reader('Middle', 3, 9),
        ],
      ).readerResults('Rate');
      expect(
        readers.map((reader) => reader.fullName),
        ['High', 'Middle', 'Low', 'None'],
      );
    });
  });

  testWidgets('Filters opened from Home should show their books in Search',
      (tester) async {
    await startApp(tester, _server());

    // The Readers tab was open before.
    await tester.tap(find.byIcon(Icons.search_rounded).last);
    await settle(tester);
    await tester.tap(find.text('Readers'));
    await settle(tester);
    await tester.tap(find.byIcon(Icons.home_outlined));
    await settle(tester);

    await tester.tap(find.byIcon(Icons.filter_list_rounded));
    await settle(tester);
    await scrollAndTap(tester, find.text('For sale only'));
    await scrollAndTap(tester, find.text('Show books'));

    expect(find.text('Trending near you'), findsOneWidget);
    expect(find.widgetWithText(BookListCard, 'Dune'), findsWidgets);
    expect(find.widgetWithText(BookListCard, 'Emma'), findsNothing);
    expect(find.widgetWithText(HiveSearchBar, '1'), findsOneWidget);
  });

  testWidgets('Search should offer the field and show ratings', (tester) async {
    await startApp(tester, _server());
    // Emma has no reviews.
    expect(find.text('0.0'), findsNothing);
    expect(find.text('Not rated yet'), findsWidgets);

    await tester.tap(find.byIcon(Icons.search_rounded).last);
    await settle(tester);
    expect(find.text('4.0'), findsOneWidget);
    expect(find.text('4.0 (1)'), findsNothing);

    await tester.enterText(find.byType(TextField), 'austen');
    await settle(tester);
    expect(find.widgetWithText(BookListCard, 'Emma'), findsWidgets);
    await tester.tap(find.text('All'));
    await settle(tester);
    await tester.tap(find.text('ISBN').last);
    await settle(tester);
    expect(find.byType(BookListCard), findsNothing);

    await tester.enterText(find.byType(TextField), '');
    await tester.tap(find.text('Readers'));
    await settle(tester);
    expect(find.text('4.5'), findsOneWidget);
    expect(find.text('Not rated yet'), findsOneWidget);
    await tester.tap(find.text('Sort by'));
    await settle(tester);
    await tester.tap(find.text('Rate').last);
    await settle(tester);
    double top(String name) => tester.getTopLeft(find.text(name)).dy;
    expect(top('Samir Old'), lessThan(top('Nina Patel')));
    expect(top('Nina Patel'), lessThan(top('Lina Noui')));
  });

  testWidgets('Tapping a seller should open the listing', (tester) async {
    await startApp(tester, _server(), route: AppRoutes.bookDetailsPath('dune'));
    await scrollAndTap(tester, find.textContaining('Available from'));
    expect(find.text('Buy book'), findsNothing);
    await scrollAndTap(
      tester,
      find.descendant(
        of: find.byType(SellerRowCard),
        matching: find.text('Nina Patel'),
      ),
    );
    expect(find.text('Book for sale'), findsOneWidget);
    expect(find.text('Contact seller'), findsOneWidget);
    expect(find.text('Nina Patel'), findsOneWidget);
    expect(find.text("View Nina's Store"), findsOneWidget);
  });
}
