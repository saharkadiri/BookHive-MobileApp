import 'package:bookhive_mvp/core/localization/error_localization.dart';
import 'package:bookhive_mvp/core/models/ad_model.dart';
import 'package:bookhive_mvp/core/models/book_model.dart';
import 'package:bookhive_mvp/core/models/library_entry_model.dart';
import 'package:bookhive_mvp/core/models/listing_model.dart';
import 'package:bookhive_mvp/core/models/notification_model.dart';
import 'package:bookhive_mvp/core/models/package_model.dart';
import 'package:bookhive_mvp/core/utils/featured_order.dart';
import 'package:bookhive_mvp/core/utils/formatters.dart';
import 'package:bookhive_mvp/core/utils/spoiler_markup.dart';
import 'package:bookhive_mvp/core/utils/validators.dart';
import 'package:bookhive_mvp/features/ads/logic/ads_cubit.dart';
import 'package:bookhive_mvp/features/discovery/data/open_library_service.dart';
import 'package:bookhive_mvp/features/library/logic/library_bloc.dart';
import 'package:bookhive_mvp/features/notifications/logic/notification_target.dart';
import 'package:bookhive_mvp/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:bookhive_mvp/features/store/logic/store_bloc.dart';
import 'package:bookhive_mvp/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

BookModel _bookWithId(String id) => BookModel.fromRow({
      'id': id,
      'title': 'Book',
      'author': 'Author',
    });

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
  String bookId = 'b1',
  bool isBoosted = false,
}) =>
    StoreListingModel(
      id: id,
      bookId: bookId,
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
    expect(isValidUsername('lina.reads'), isTrue);
    expect(isValidUsername('li'), isFalse);
  });

  test('Only Algerian phone numbers are accepted', () {
    for (final number in [
      '0551234567',
      '06 61.23-45 67',
      '0770123456',
      '021234567',
      '031 23 45 67',
      '041234567',
      '+213 551 23 45 67',
      '00213551234567',
      '+21321234567',
      '0021321234567',
    ]) {
      expect(isValidPhone(number), isTrue, reason: number);
    }
    for (final number in [
      '',
      'call me',
      '055123456',
      '05512345678',
      '0851234567',
      '0212345678',
      '+2130551234567',
      '+33612345678',
      '551234567',
    ]) {
      expect(isValidPhone(number), isFalse, reason: number);
    }
  });

  test('A phone number stops at its full length while typing', () {
    String typed(String text) {
      var value = TextEditingValue.empty;
      for (final char in text.split('')) {
        final next = value.text + char;
        value = const PhoneInputFormatter().formatEditUpdate(
          value,
          TextEditingValue(
            text: next,
            selection: TextSelection.collapsed(offset: next.length),
          ),
        );
      }
      return value.text;
    }

    expect(typed('0551 23 45 67 89'), '0551 23 45 67');
    expect(typed('021 23 45 67 89'), '021 23 45 67');
    expect(typed('+213 551 23 45 67 8'), '+213 551 23 45 67');
    expect(typed('00213 21 23 45 678'), '00213 21 23 45 67');
    expect(typed('a05x5+1'), '0551');

    const old = TextEditingValue(text: '123456789012345');
    const shorter = TextEditingValue(text: '12345678901234');
    expect(
      const PhoneInputFormatter().formatEditUpdate(old, shorter),
      shorter,
    );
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

  test('Store filters and featured sellers', () {
    final state = StoreState(
      listings: [
        _listing('cheap', price: 500),
        _listing('boosted', price: 2000, isBoosted: true),
        _listing('swap', type: ListingType.exchange),
        _listing('sold', status: ListingStatus.sold),
        _listing('other', seller: 'u2'),
      ],
    );
    expect(_ids(state.browseListings), ['boosted', 'cheap', 'swap', 'other']);
    expect(
      _ids(state.copyWith(activeFilter: 'For exchange').browseListings),
      ['swap'],
    );

    final priced = state.copyWith(maxPriceDa: 600);
    expect(_ids(priced.browseListings), ['cheap', 'swap']);
    expect(priced.activeFilterCount, 1);

    final swapsOnly = priced.copyWith(activeFilter: 'For exchange');
    expect(_ids(swapsOnly.browseListings), ['swap']);
    expect(swapsOnly.activeFilterCount, 0);
  });

  test('Featured sellers take turns, and the first one changes every day', () {
    final listings = [
      _listing('plain', seller: 'z'),
      for (final seller in ['a', 'b', 'c'])
        for (final n in [1, 2])
          _listing('$seller$n', seller: seller, isBoosted: true),
    ];
    final firsts = <String>{};
    for (var day = 1; day <= 3; day++) {
      final ids = _ids(featuredFirst(listings, today: DateTime(2026, 3, day)));
      expect(ids.last, 'plain');
      expect({for (final id in ids.take(3)) id[0]}, {'a', 'b', 'c'});
      firsts.add(ids.first);
    }
    expect(firsts, {'a1', 'b1', 'c1'});
  });

  test('Only available books for sale are featured, up to the maximum', () {
    final books = [for (var i = 1; i <= 8; i++) _bookWithId('b$i')];
    StoreListingModel sold(
      int book, {
      ListingStatus status = ListingStatus.available,
      ListingType type = ListingType.sale,
    }) =>
        _listing('l$book',
            bookId: 'b$book', isBoosted: true, status: status, type: type);
    final listings = [
      sold(8),
      sold(7, status: ListingStatus.sold),
      sold(6, type: ListingType.exchange),
      sold(5),
      sold(9),
    ];
    List<String> order({int? max}) => [
          for (final book in featuredBooksFirst(books, listings, max: max))
            book.id,
        ];
    expect(order(), ['b8', 'b5', 'b1', 'b2', 'b3', 'b4', 'b6', 'b7']);
    expect(order(max: 1).take(2), ['b8', 'b1']);
  });

  test('Ads rotate between advertisers and never repeat on a page', () {
    AdModel ad(String id, String owner) => AdModel(
          id: id,
          ownerId: owner,
          title: id,
          body: '',
          opens: AdTarget.store,
          until: DateTime.now().add(const Duration(days: 1)),
        );
    final state = AdsState([ad('a1', 'a'), ad('b1', 'b'), ad('a2', 'a')]);
    expect(state.adFor(AdPage.home)!.id, 'a1');
    expect(state.adFor(AdPage.search)!.id, 'b1');
    expect(state.adFor(AdPage.store)!.id, 'a1');
    final community = [
      for (var i = 0; i < 4; i++) state.adFor(AdPage.community, i)?.id,
    ];
    expect(community, ['b1', 'a1', 'a2', null]);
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
