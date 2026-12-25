import 'dart:convert';
import 'dart:io';

import 'package:bookhive_mvp/core/database/db_helper.dart';
import 'package:bookhive_mvp/core/models/book_model.dart';
import 'package:bookhive_mvp/core/models/exchange_proposal_model.dart';
import 'package:bookhive_mvp/core/models/library_entry_model.dart';
import 'package:bookhive_mvp/core/models/listing_model.dart';
import 'package:bookhive_mvp/core/models/notification_model.dart';
import 'package:bookhive_mvp/core/models/package_model.dart';
import 'package:bookhive_mvp/core/models/user_model.dart';
import 'package:bookhive_mvp/core/services/media_service.dart';
import 'package:bookhive_mvp/core/services/service_locator.dart';
import 'package:bookhive_mvp/features/discovery/data/book_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Runs the repositories of the app against a real database.
///
/// Never point it at the production project: it creates accounts and books.
///
///   flutter test test/backend_test.dart \
///     --dart-define=RUN_BACKEND_TESTS=true \
///     --dart-define=SUPABASE_URL=http://127.0.0.1:54321 \
///     --dart-define=SUPABASE_PUBLISHABLE_KEY=local
const _enabled = bool.fromEnvironment('RUN_BACKEND_TESTS');

const _password = 'reader123';
final _run = DateTime.now().millisecondsSinceEpoch;
final _png = PickedPhoto(
  bytes: base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  ),
  extension: 'png',
  contentType: 'image/png',
);

String _email(String name) => '$name.$_run@example.com';

Future<UserModel> _signUp(String name, String phone) async {
  final result = await ServiceLocator.auth.signUp(
    fullName: name,
    email: _email(name.split(' ').first.toLowerCase()),
    phone: phone,
    password: _password,
  );
  expect(result.success, isTrue, reason: result.message);
  return result.data!;
}

Future<UserModel> _logIn(String name) async {
  await ServiceLocator.auth.logout();
  final result =
      await ServiceLocator.auth.login(email: _email(name), password: _password);
  expect(result.success, isTrue, reason: result.message);
  return result.data!;
}

Future<BookModel> _addBook(String title, {String genre = 'Fiction'}) async {
  final result = await ServiceLocator.books.addBook(
    NewBook(
      title: '$title $_run',
      author: 'Test Author',
      genre: genre,
      language: 'English',
      pages: 200,
    ),
  );
  expect(result.success, isTrue, reason: result.message);
  return result.data!;
}

StoreListingModel _listing(
        BookModel book, UserModel seller, ListingType type) =>
    StoreListingModel(
      id: '',
      bookId: book.id,
      title: book.title,
      author: book.author,
      description: 'Clean pages.',
      genre: book.genre,
      condition: 'Good',
      format: 'Paperback',
      language: 'English',
      type: type,
      priceDa: type == ListingType.sale ? 1500 : null,
      exchangeNote: type == ListingType.exchange ? 'Fantasy' : null,
      sellerId: seller.id,
      sellerName: seller.fullName,
      sellerUsername: seller.username,
      sellerCity: seller.city,
      sellerPhone: seller.phone,
      coverStartColor: Colors.amber,
      coverEndColor: Colors.brown,
    );

Future<List<NotificationType>> _alerts() async => [
      for (final item
          in await ServiceLocator.notifications.fetchNotifications())
        item.type,
    ];

void main() {
  if (!_enabled) {
    test('Backend tests', () {}, skip: 'Set RUN_BACKEND_TESTS=true to run.');
    return;
  }
  TestWidgetsFlutterBinding.ensureInitialized();

  late UserModel lina;
  late UserModel nina;
  late BookModel linaBook;
  late BookModel ninaBook;

  setUpAll(() async {
    HttpOverrides.global = null;
    SharedPreferences.setMockInitialValues({});
    await ServiceLocator.setup();
    nina = await _signUp('Nina Patel', '0555 11 22 33');
    ninaBook = await _addBook('The Bee Sting');
    lina = await _signUp('Lina Noui', '0555 44 55 66');
    linaBook = await _addBook('Honey & Spice', genre: 'Romance');
  });

  test('An account keeps its details, and usernames are unique', () async {
    await _logIn('lina');
    expect(lina.fullName, 'Lina Noui');
    expect(lina.phone, '0555 44 55 66');
    expect(lina.username, isNotEmpty);

    final updated = await ServiceLocator.auth.updateProfile(
      lina.copyWith(
        username: 'lina.$_run',
        bio: 'Finding myself between pages.',
        city: 'Algiers',
        favoriteGenres: ['Romance', 'Mystery'],
      ),
    );
    expect(updated.success, isTrue, reason: updated.message);

    final again = await _logIn('lina');
    expect(again.username, 'lina.$_run');
    expect(again.bio, 'Finding myself between pages.');
    expect(again.favoriteGenres, ['Romance', 'Mystery']);
    lina = again;

    await _logIn('nina');
    final taken = await ServiceLocator.auth
        .updateProfile(nina.copyWith(username: 'lina.$_run'));
    expect(taken.success, isFalse);
    expect(taken.message.toLowerCase(), contains('taken'));

    final wrong = await ServiceLocator.auth
        .login(email: _email('lina'), password: 'wrong-password1');
    expect(wrong.success, isFalse);
  });

  test('A photo is stored and shown on the profile', () async {
    await _logIn('lina');
    final result = await ServiceLocator.auth.uploadAvatar(_png);
    expect(result.success, isTrue, reason: result.message);
    lina = await _logIn('lina');
    expect(lina.avatarUrl, contains('profile-avatars'));
  });

  test('Shelves, progress and notes are saved, changed and removed', () async {
    await _logIn('lina');
    final library = ServiceLocator.library;
    await library.setBookStatus(book: ninaBook, status: ReadingStatus.reading);
    await library.updateProgress(bookId: ninaBook.id, currentPage: 50);
    await library.addNote(bookId: ninaBook.id, pageNumber: 50, text: 'Hm.');

    LibraryEntryModel entryOf(List<LibraryEntryModel> all) =>
        all.firstWhere((entry) => entry.book.id == ninaBook.id);

    var entry = entryOf(await library.fetchLibrary());
    expect(entry.status, ReadingStatus.reading);
    expect(entry.currentPage, 50);
    expect(entry.startedAt, isNotNull);
    expect(entry.notes.single.isPrivate, isTrue);

    // An older version of the app could pause a book.
    await sl<SupabaseClient>()
        .from('library_entries')
        .update({'status': 'paused'})
        .eq('user_id', lina.id)
        .eq('book_id', ninaBook.id);
    entry = entryOf(await library.fetchLibrary());
    expect(entry.pace, ReadingPace.paused);
    expect(entry.currentPage, 50);
    await library.updateProgress(bookId: ninaBook.id, currentPage: 60);
    entry = entryOf(await library.fetchLibrary());
    expect(entry.pace, ReadingPace.active);

    final noteId = entry.notes.single.id;
    await library.editNote(
      bookId: ninaBook.id,
      noteId: noteId,
      pageNumber: 51,
      text: 'Better now.',
    );
    await library.setNoteShared(
      bookId: ninaBook.id,
      noteId: noteId,
      isShared: true,
    );
    final shared = await ServiceLocator.books.fetchSharedNotes(ninaBook.id);
    expect(shared.single.note.text, 'Better now.');

    await library.updateProgress(bookId: ninaBook.id, currentPage: 200);
    entry = entryOf(await library.fetchLibrary());
    expect(entry.status, ReadingStatus.finished);
    expect(entry.completedAt, isNotNull);

    await library.deleteNote(bookId: ninaBook.id, noteId: noteId);
    await library.removeBook(ninaBook.id);
    expect(
      (await library.fetchLibrary()).where((e) => e.book.id == ninaBook.id),
      isEmpty,
    );
  });

  test('Changes made offline reach the account later', () async {
    await _logIn('lina');
    final client = sl<SupabaseClient>();
    await ServiceLocator.library
        .setBookStatus(book: linaBook, status: ReadingStatus.reading);
    await DbHelper.instance.enqueueMutation(
      type: 'reading_note_insert',
      ownerId: 'someone-else',
      bookId: linaBook.id,
      payload: {
        'user_id': 'someone-else',
        'book_id': linaBook.id,
        'text': 'Not mine',
      },
    );
    await DbHelper.instance.enqueueMutation(
      type: 'reading_note_insert',
      ownerId: lina.id,
      bookId: linaBook.id,
      payload: {
        'user_id': lina.id,
        'book_id': linaBook.id,
        'page_number': 3,
        'text': 'Written on the train',
        'local_note_id': 'local_1',
      },
    );
    final result = await ServiceLocator.sync.syncNow();
    expect(result.success, isTrue, reason: result.message);
    final notes = await client
        .from('reading_notes')
        .select('text')
        .eq('user_id', lina.id);
    expect(notes.map((row) => row['text']), ['Written on the train']);
    expect(DbHelper.instance.pendingMutations, hasLength(1));
    await DbHelper.instance.removePendingMutation(
      DbHelper.instance.pendingMutations.single['localId'] as int,
    );
  });

  test('Ratings and reviews of a book', () async {
    lina = await _logIn('lina');
    final books = ServiceLocator.books;
    await books.addComment(
      bookId: ninaBook.id,
      author: lina,
      rating: 5,
      comment: 'Loved it.',
    );
    // Rating again keeps the comment.
    await books.rateBook(bookId: ninaBook.id, rating: 4, author: lina);
    var book =
        (await books.fetchBooks()).firstWhere((b) => b.id == ninaBook.id);
    expect(book.averageRating, 4);
    expect(book.reviews.single.comment, 'Loved it.');

    await _logIn('nina');
    final liked = await books.toggleReviewLike(book.reviews.single);
    expect(liked.success, isTrue, reason: liked.message);

    await _logIn('lina');
    expect(await _alerts(), contains(NotificationType.reviewLiked));
    book = (await books.fetchBooks()).firstWhere((b) => b.id == ninaBook.id);
    expect(book.userRating, 4);
  });

  test('Posts, likes, comments, hiding and reporting', () async {
    lina = await _logIn('lina');
    final community = ServiceLocator.community;
    final created = await community.createPost(
      text: 'The end: ||she stays||',
      taggedBookId: ninaBook.id,
      photo: _png,
    );
    expect(created.success, isTrue, reason: created.message);
    final post = created.data!;
    expect(post.isSpoiler, isFalse);
    // An older version of the app could blur a whole post.
    await sl<SupabaseClient>()
        .from('community_posts')
        .update({'is_spoiler': true}).eq('id', post.id);
    expect(post.photoUrl, isNotNull);

    nina = await _logIn('nina');
    await community.setLiked(post.id, isLiked: true);
    final commented =
        await community.addPostComment(postId: post.id, text: 'Same!');
    expect(commented.data!.comments.single.text, 'Same!');
    expect((await community.fetchPost(post.id))!.isLiked, isTrue);

    final notMine = await community.editPost(post: post, text: 'Hacked');
    expect(notMine.success, isFalse);

    await community.setHidden(post.id, isHidden: true);
    expect(await community.fetchHiddenPostIds(), contains(post.id));
    await community.setHidden(post.id, isHidden: false);
    expect(await community.fetchHiddenPostIds(), isEmpty);
    final reported = await community.reportPost(post.id, 'spam');
    expect(reported.success, isTrue, reason: reported.message);

    await _logIn('lina');
    expect(
      await _alerts(),
      containsAll([NotificationType.postLiked, NotificationType.postCommented]),
    );
    final edited = await community.editPost(
      post: post,
      text: 'New text',
      removePhoto: true,
    );
    expect(edited.data!.text, 'New text');
    expect(edited.data!.photoUrl, isNull);
    expect(edited.data!.taggedBookId, ninaBook.id);
    expect(edited.data!.isSpoiler, isTrue);
    expect((await community.deletePost(edited.data!)).success, isTrue);
    expect(await community.fetchPost(post.id), isNull);
  });

  test('A book is listed for sale, saved, changed and removed', () async {
    lina = await _logIn('lina');
    await ServiceLocator.library
        .setBookStatus(book: ninaBook, status: ReadingStatus.wantToRead);

    nina = await _logIn('nina');
    final store = ServiceLocator.store;
    final added = await store.addListing(
      _listing(ninaBook, nina, ListingType.sale),
      photo: _png,
    );
    expect(added.success, isTrue, reason: added.message);
    final listing = added.data!;
    expect(listing.photoUrl, contains('listing-photos'));

    await _logIn('lina');
    expect(await _alerts(), contains(NotificationType.wishlistForSale));
    final seen = (await store.fetchListings())
        .firstWhere((item) => item.id == listing.id);
    expect(seen.sellerPhone, '0555 11 22 33');
    expect((await store.toggleSaved(seen)).data!.isSaved, isTrue);
    expect((await store.updateListing(seen.copyWith(priceDa: 1))).success,
        isFalse);
    final review = await ServiceLocator.profiles.reviewSeller(
      sellerId: nina.id,
      rating: 5,
      comment: 'Fast and kind.',
    );
    expect(review.success, isTrue, reason: review.message);
    final reader = await ServiceLocator.profiles.fetchReader(nina.id);
    expect(reader!.reader.sellerRating, 5);
    expect(reader.reader.recentFeedback.single.comment, 'Fast and kind.');

    await _logIn('nina');
    expect(
      await _alerts(),
      containsAll([
        NotificationType.listingSaved,
        NotificationType.sellerReviewed,
      ]),
    );
    final changed = await store.updateListing(
      listing.copyWith(priceDa: 1200, status: ListingStatus.sold),
    );
    expect(changed.data!.priceDa, 1200);
    expect(changed.data!.status, ListingStatus.sold);
    expect((await store.removeListing(changed.data!)).success, isTrue);
    expect(
      (await store.fetchListings()).where((item) => item.id == listing.id),
      isEmpty,
    );
  });

  test('One active listing of each type per book', () async {
    nina = await _logIn('nina');
    final store = ServiceLocator.store;
    final book = await _addBook('Twice');
    final sale =
        (await store.addListing(_listing(book, nina, ListingType.sale))).data!;
    final exchange =
        await store.addListing(_listing(book, nina, ListingType.exchange));
    expect(exchange.success, isTrue, reason: exchange.message);

    final twice =
        await store.addListing(_listing(book, nina, ListingType.sale));
    expect(twice.success, isFalse);
    expect(twice.message, 'You already have this book listed for sale.');

    // Once the first one is sold, another can be listed. The sold one can then
    // not become active again.
    final sold =
        (await store.updateListing(sale.copyWith(status: ListingStatus.sold)))
            .data!;
    final second =
        await store.addListing(_listing(book, nina, ListingType.sale));
    expect(second.success, isTrue, reason: second.message);
    final again = await store
        .updateListing(sold.copyWith(status: ListingStatus.available));
    expect(again.success, isFalse);
    expect(again.message, 'You already have this book listed for sale.');
    for (final listing in [sold, second.data!, exchange.data!]) {
      expect((await store.removeListing(listing)).success, isTrue);
    }
  });

  test('An exchange: offer, withdraw, decline, accept', () async {
    nina = await _logIn('nina');
    final listing = (await ServiceLocator.store
            .addListing(_listing(ninaBook, nina, ListingType.exchange)))
        .data!;

    lina = await _logIn('lina');
    final offered = (await ServiceLocator.store
            .addListing(_listing(linaBook, lina, ListingType.exchange)))
        .data!;
    final exchanges = ServiceLocator.exchanges;
    Future<String> offer() async {
      final result = await exchanges.propose(
        listingId: listing.id,
        offeredBookId: linaBook.id,
        offeredListingId: offered.id,
        condition: 'Good',
        format: 'Paperback',
        message: 'Shall we swap?',
        handover: 'Algiers',
      );
      expect(result.success, isTrue, reason: result.message);
      return result.data!;
    }

    // One waiting offer at a time.
    final first = await offer();
    final twice = await exchanges.propose(
      listingId: listing.id,
      offeredBookId: linaBook.id,
      condition: 'Good',
    );
    expect(twice.success, isFalse);
    expect((await exchanges.withdraw(first)).success, isTrue);

    // Only the owner of the book can answer.
    final second = await offer();
    expect((await exchanges.respond(second, accept: true)).success, isFalse);
    expect(await exchanges.contact(second), isNull);
    await _logIn('nina');
    expect(await _alerts(), contains(NotificationType.exchangeProposal));
    expect((await exchanges.respond(second, accept: false)).success, isTrue);

    await _logIn('lina');
    expect(await _alerts(), contains(NotificationType.exchangeDeclined));
    final third = await offer();
    await _logIn('nina');
    final accepted = await exchanges.respond(third, accept: true);
    expect(accepted.success, isTrue, reason: accepted.message);
    expect(await exchanges.contact(third), '0555 44 55 66');

    await _logIn('lina');
    final proposal = (await exchanges.fetchProposals())
        .firstWhere((item) => item.id == third);
    expect(proposal.status, ExchangeStatus.accepted);
    expect(proposal.offeredBook!.title, linaBook.title);
    expect(proposal.wantedBook.title, ninaBook.title);
    expect(proposal.message, 'Shall we swap?');
    expect(await exchanges.contact(third), '0555 11 22 33');
    final listings = await ServiceLocator.store.fetchListings();
    for (final id in [listing.id, offered.id]) {
      expect(
        listings.firstWhere((item) => item.id == id).status,
        ListingStatus.reserved,
      );
    }
  });

  test('Goals and finish-by dates', () async {
    lina = await _logIn('lina');
    final profiles = ServiceLocator.profiles;
    await profiles.saveTargets(lina.id, yearly: 24, monthly: 2);
    await profiles.saveDeadline(lina.id, linaBook.id, DateTime(2027, 1, 20));
    var goals = await profiles.fetchGoals(lina.id);
    expect(goals!.yearlyTarget, 24);
    expect(goals.monthlyTarget, 2);
    expect(goals.bookDeadlines, {linaBook.id: DateTime(2027, 1, 20)});
    await profiles.removeDeadline(lina.id, linaBook.id);
    goals = await profiles.fetchGoals(lina.id);
    expect(goals!.bookDeadlines, isEmpty);
  });

  test('A package is ordered and cancelled, and cannot be self-activated',
      () async {
    lina = await _logIn('lina');
    final packages = ServiceLocator.packages;
    final prices = await packages.fetchPrices();
    expect(prices, hasLength(9));
    final price = prices.firstWhere(
      (p) => p.package == BookHivePackage.plus && p.months == 3,
    );
    expect(price.totalDzd, 1350);
    final order = await packages.order(price);
    expect(order.success, isTrue, reason: order.message);
    await expectLater(
      sl<SupabaseClient>().rpc<void>(
        'activate_package_order',
        params: {'order_id': order.data!.id},
      ),
      throwsA(isA<PostgrestException>()),
    );
    expect((await packages.cancel(order.data!)).success, isTrue);
  });

  test('Alerts are read, marked and removed', () async {
    await _logIn('lina');
    final repository = ServiceLocator.notifications;
    var items = await repository.fetchNotifications();
    expect(items, isNotEmpty);
    await repository.markAsRead(items.first.id);
    items = await repository.fetchNotifications();
    expect(items.first.isRead, isTrue);
    await repository.markAllAsRead();
    items = await repository.fetchNotifications();
    expect(items.every((item) => item.isRead), isTrue);
    final count = items.length;
    await repository.removeNotification(items.first.id);
    expect(await repository.fetchNotifications(), hasLength(count - 1));
  });

  test('Nothing is readable after signing out', () async {
    await ServiceLocator.auth.logout();
    final client = sl<SupabaseClient>();
    for (final table in ['profiles', 'library_entries', 'exchange_proposals']) {
      List<dynamic> rows;
      try {
        rows = await client.from(table).select();
      } on PostgrestException {
        rows = const [];
      }
      expect(rows, isEmpty, reason: table);
    }
  });
}
