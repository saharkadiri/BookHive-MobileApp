import 'package:bookhive_mvp/core/localization/error_localization.dart';
import 'package:bookhive_mvp/core/models/book_model.dart';
import 'package:bookhive_mvp/core/models/library_entry_model.dart';
import 'package:bookhive_mvp/core/models/listing_model.dart';
import 'package:bookhive_mvp/core/models/notification_model.dart';
import 'package:bookhive_mvp/core/models/package_model.dart';
import 'package:bookhive_mvp/core/utils/formatters.dart';
import 'package:bookhive_mvp/core/utils/spoiler_markup.dart';
import 'package:bookhive_mvp/core/utils/validators.dart';
import 'package:bookhive_mvp/features/discovery/data/open_library_service.dart';
import 'package:bookhive_mvp/features/library/logic/library_bloc.dart';
import 'package:bookhive_mvp/features/notifications/logic/notification_target.dart';
import 'package:bookhive_mvp/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:bookhive_mvp/features/store/logic/store_bloc.dart';
import 'package:bookhive_mvp/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

const _book = BookModel(
  id: 'b1',
  title: 'Book',
  author: 'Author',
  description: '',
  genre: 'Fiction',
  year: 2020,
  pages: 300,
  averageRating: 0,
  ratingCount: 0,
  coverStartColor: Colors.amber,
  coverEndColor: Colors.brown,
);

StoreListingModel _listing(
  String id, {
  ListingType type = ListingType.sale,
  ListingStatus status = ListingStatus.available,
  int? price = 1000,
  String seller = 'u1',
  bool isBoosted = false,
  bool isSponsored = false,
}) =>
    StoreListingModel(
      id: id,
      bookId: 'b1',
      title: 'Book',
      author: 'Author',
      description: '',
      genre: 'Fiction',
      condition: 'Good',
      type: type,
      status: status,
      priceDa: type == ListingType.sale ? price : null,
      sellerId: seller,
      sellerName: 'Seller',
      sellerUsername: 'seller',
      sellerCity: '',
      sellerPhone: '',
      isBoosted: isBoosted,
      isSponsored: isSponsored,
      coverStartColor: Colors.amber,
      coverEndColor: Colors.brown,
    );

List<String> _ids(List<StoreListingModel> items) =>
    items.map((item) => item.id).toList();

void main() {
  test('Spoilers are hidden, shown again and left out of previews', () {
    expect(parseSpoilers('The end: ||she stays||.'), const [
      SpoilerPart('The end: '),
      SpoilerPart('she stays', isHidden: true),
      SpoilerPart('.'),
    ]);
    expect(withoutSpoilers('The end: ||she stays||'), 'The end: ▒▒▒');
    final hidden = toggleSpoiler('she stays', 4, 9);
    expect(hidden, 'she ||stays||');
    expect(toggleSpoiler(hidden, 6, 11), 'she stays');
  });

  test('Prices, initials and form rules', () {
    expect(formatDa(1250000), '1,250,000 DA');
    expect(initialsOf('Lina Noui'), 'LN');
    expect(initialsOf(''), 'BH');
    expect(isStrongPassword('short1'), isFalse);
    expect(isStrongPassword('longenough'), isFalse);
    expect(isStrongPassword('longenough1'), isTrue);
    expect(isValidPhone('+213 551 23 45 67'), isTrue);
    expect(isValidPhone('call me'), isFalse);
    expect(isValidUsername('lina.reads'), isTrue);
    expect(isValidUsername('li'), isFalse);
  });

  group('A book in the library', () {
    final monday = DateTime(2026, 3, 2);
    const wanted = LibraryEntryModel(
      book: _book,
      status: ReadingStatus.wantToRead,
    );

    test('keeps its dates through pause, finish and re-read', () {
      final reading = wanted.movedTo(ReadingStatus.reading, now: monday);
      expect(reading.startedAt, monday);

      // An older version of the app could pause a book.
      final paused = LibraryEntryModel.fromJson({
        ...reading.copyWith(currentPage: 40).toJson(),
        'pace': 'paused',
      });
      expect(paused.pace, ReadingPace.paused);
      final resumed =
          paused.movedTo(ReadingStatus.reading, now: DateTime(2026, 3, 5));
      expect(resumed.pace, ReadingPace.active);
      expect(resumed.currentPage, 40);
      expect(resumed.startedAt, monday);

      final finished =
          paused.movedTo(ReadingStatus.finished, now: DateTime(2026, 3, 9));
      expect(finished.currentPage, 300);
      expect(finished.completedAt, DateTime(2026, 3, 9));

      final again =
          finished.movedTo(ReadingStatus.reading, now: DateTime(2026, 6));
      expect(again.currentPage, 0);
      expect(again.startedAt, DateTime(2026, 6));
      expect(again.completedAt, isNull);
    });

    test('counts for the goal of the year and month it was finished in', () {
      final state = LibraryState(
        entries: [
          wanted.movedTo(ReadingStatus.finished, now: monday),
          wanted.movedTo(ReadingStatus.finished, now: DateTime(2026, 5)),
          wanted.movedTo(ReadingStatus.finished, now: DateTime(2025, 3)),
        ],
      );
      expect(state.finishedIn(2026), 2);
      expect(state.finishedIn(2026, 3), 1);
      expect(state.finishedIn(2024), 0);
    });
  });

  test('Store filters, boosted sellers and the sponsored slot', () {
    final state = StoreState(
      listings: [
        _listing('cheap', price: 500),
        _listing('boosted', price: 2000, isBoosted: true),
        _listing('swap', type: ListingType.exchange),
        _listing('sold', status: ListingStatus.sold),
        _listing('ad', seller: 'u2', isSponsored: true),
      ],
    );
    expect(_ids(state.browseListings), ['boosted', 'cheap', 'swap', 'ad']);
    expect(
      _ids(state.copyWith(activeFilter: 'For exchange').browseListings),
      ['swap'],
    );
    expect(_ids(state.copyWith(maxPriceDa: 600).browseListings), ['cheap']);
    expect(_ids(state.sponsoredFor('u1')), ['ad']);
    expect(state.sponsoredFor('u2'), isEmpty);
  });

  test('Open Library answers become books', () {
    final books = OpenLibraryService.parse([
      {
        'title': 'Yellowface',
        'author_name': ['R. F. Kuang'],
        'first_publish_year': 2023,
        'number_of_pages_median': 336,
        'cover_i': 42,
        'isbn': ['0008532770', '9780008532772'],
        'language': ['eng'],
        'subject': ['Satire'],
      },
      {'title': 'No author'},
    ]);
    expect(books, hasLength(1));
    expect(books.single.isbn, '9780008532772');
    expect(books.single.language, 'English');
    expect(books.single.coverUrl, contains('/42-M.jpg'));
  });

  test('Longer packages show their discount', () {
    const price = PackagePrice(
      package: BookHivePackage.plus,
      months: 12,
      totalDzd: 4800,
    );
    expect(price.discountAgainst(500), 20);
    expect(price.monthlyDzd, 400);
  });

  test('Alerts and errors read correctly in every language', () async {
    await initializeDateFormatting();
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = lookupAppLocalizations(locale);
      for (final type in NotificationType.values) {
        final item = NotificationModel(
          id: 'n',
          type: type,
          createdAt: DateTime(2026),
          actorName: 'Nina',
          primaryBold: 'Yellowface',
          secondaryBold: type == NotificationType.listingSaved
              ? '5'
              : type == NotificationType.readingReminder
                  ? '2026-12-26'
                  : 'Circe',
        );
        final sentence = notificationSentence(l10n, item);
        expect('*'.allMatches(sentence).length.isEven, isTrue);
        expect(sentence, isNot(contains('{')));
        expect(sentence, isNot(contains('2026-12-26')));
        expect(notificationTarget(item), anyOf(isNull, startsWith('/')));
      }
      expect(
        localizedError(l10n, 'Invalid login credentials'),
        l10n.errorWrongLogin,
      );
    }
  });
}
