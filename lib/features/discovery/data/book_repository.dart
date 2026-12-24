import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/database/db_helper.dart';
import '../../../core/models/book_model.dart';
import '../../../core/models/library_entry_model.dart';
import '../../../core/models/return_result.dart';
import '../../../core/models/user_model.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/network_errors.dart';

/// A book to add to the catalogue, typed in or found on Open Library.
class NewBook {
  final String title;
  final String author;
  final String description;
  final String genre;
  final String language;
  final int? pages;
  final int? year;
  final String isbn;
  final String? coverUrl;

  const NewBook({
    required this.title,
    required this.author,
    this.description = '',
    this.genre = '',
    this.language = '',
    this.pages,
    this.year,
    this.isbn = '',
    this.coverUrl,
  });
}

class SharedNote {
  final ReadingNote note;
  final String authorId;
  final String authorName;

  const SharedNote({
    required this.note,
    required this.authorId,
    required this.authorName,
  });
}

class BookRepository {
  static const _coverPalettes = [
    (Color(0xFFD9958F), Color(0xFFB56B65), Color(0xFF2B1412)),
    (Color(0xFFF6C619), Color(0xFFD69F10), Color(0xFF1F160A)),
    (Color(0xFF28594B), Color(0xFF1A3A31), Colors.white),
    (Color(0xFF21425A), Color(0xFF152A3B), Colors.white),
    (Color(0xFF5D3487), Color(0xFF3E1F5E), Colors.white),
  ];

  final DbHelper _db;
  final SupabaseClient _supabase;

  BookRepository(this._db, this._supabase);

  Future<List<BookModel>> fetchBooks() async {
    await _db.init();
    try {
      final books = await _loadBooks();
      _db.books
        ..clear()
        ..addAll(books);
      await _db.persistAll();
      return List.unmodifiable(books);
    } catch (error) {
      if (isOfflineError(error) && _db.books.isNotEmpty) {
        return List.unmodifiable(_db.books);
      }
      rethrow;
    }
  }

  Future<List<BookModel>> _loadBooks({String? onlyId}) async {
    var bookQuery = _supabase.from('books').select();
    var reviewQuery = _supabase.from('book_reviews').select();
    var listingQuery = _supabase
        .from('marketplace_listings')
        .select('book_id, price_da')
        .eq('status', 'active')
        .eq('listing_type', 'sale');
    if (onlyId != null) {
      bookQuery = bookQuery.eq('id', onlyId);
      reviewQuery = reviewQuery.eq('book_id', onlyId);
      listingQuery = listingQuery.eq('book_id', onlyId);
    }
    final [rows, reviews, listings, likes, profiles] = await Future.wait([
      bookQuery.order('created_at', ascending: false),
      reviewQuery.order('created_at', ascending: false),
      listingQuery,
      _supabase.from('review_likes').select('review_id, user_id'),
      _supabase.from('public_profiles').select('id, full_name, city'),
    ]);

    final userId = _supabase.auth.currentUser?.id;
    final profilesById = {for (final row in profiles) row['id']: row};
    final likesByReview = <Object?, Set<Object?>>{};
    for (final row in likes) {
      likesByReview.putIfAbsent(row['review_id'], () => {}).add(row['user_id']);
    }
    final reviewsByBook = <Object?, List<BookReview>>{};
    for (final row in reviews) {
      final profile = profilesById[row['author_id']];
      final name = profile?['full_name'] as String? ?? '';
      final likers = likesByReview[row['id']] ?? const {};
      reviewsByBook.putIfAbsent(row['book_id'], () => []).add(
            BookReview(
              id: row['id'] as String,
              bookId: row['book_id'] as String,
              authorId: row['author_id'] as String,
              authorName: name,
              authorInitials: initialsOf(name),
              city: profile?['city'] as String? ?? '',
              rating: (row['rating'] as num).toInt(),
              comment: row['comment'] as String? ?? '',
              timeAgo: timeAgoLabel(parseDate(row['created_at'])),
              likesCount: likers.length,
              isLiked: likers.contains(userId),
            ),
          );
    }
    final lowestPrices = <Object?, int>{};
    for (final row in listings) {
      final price = (row['price_da'] as num?)?.toInt();
      if (price == null) continue;
      lowestPrices.update(
        row['book_id'],
        (lowest) => price < lowest ? price : lowest,
        ifAbsent: () => price,
      );
    }

    return [
      for (final row in rows)
        withReviews(
          BookModel.fromRow(row),
          reviewsByBook[row['id']] ?? const [],
          userId: userId,
        ).copyWith(lowestPriceDa: lowestPrices[row['id']]),
    ];
  }

  /// Calculates the average and the star breakdown of [book] from [reviews].
  static BookModel withReviews(
    BookModel book,
    List<BookReview> reviews, {
    String? userId,
  }) {
    final total = reviews.length;
    final sum = reviews.fold<int>(0, (sum, review) => sum + review.rating);
    final own = reviews.where((review) => review.authorId == userId);
    return book.copyWith(
      reviews: reviews,
      ratingCount: total,
      averageRating:
          total == 0 ? 0 : double.parse((sum / total).toStringAsFixed(1)),
      ratingBreakdown: {
        for (var star = 1; star <= 5; star++)
          star: total == 0
              ? 0
              : (reviews.where((r) => r.rating == star).length * 100 / total)
                  .round(),
      },
      userRating: own.isEmpty ? null : own.first.rating,
    );
  }

  Future<List<UserModel>> fetchReaders() async {
    await _db.init();
    try {
      final rows = await _supabase
          .from('public_profiles')
          .select()
          .order('full_name');
      final readers = rows.map(UserModel.fromPublicRow).toList();
      _db.readers
        ..clear()
        ..addAll(readers);
      await _db.persistAll();
      return List.unmodifiable(readers);
    } catch (error) {
      if (isOfflineError(error) && _db.readers.isNotEmpty) {
        return List.unmodifiable(_db.readers);
      }
      rethrow;
    }
  }

  /// Saves the stars alone, so an existing written comment stays as it is.
  Future<ReturnResult<BookModel>> rateBook({
    required String bookId,
    required int rating,
    required UserModel author,
  }) =>
      _saveReview(
        bookId: bookId,
        rating: rating,
        author: author,
        success: 'Saved your $rating-star rating!',
      );

  Future<ReturnResult<BookModel>> addComment({
    required String bookId,
    required UserModel author,
    required int rating,
    required String comment,
  }) =>
      _saveReview(
        bookId: bookId,
        rating: rating,
        comment: comment.trim(),
        author: author,
        success: 'Review posted!',
      );

  Future<ReturnResult<BookModel>> _saveReview({
    required String bookId,
    required int rating,
    String? comment,
    required UserModel author,
    required String success,
  }) async {
    if (rating < 1 || rating > 5) {
      return const ReturnResult.error('Rating must be between 1 and 5.');
    }
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null || userId != author.id) {
      return const ReturnResult.error('Sign in to rate a book.');
    }
    final payload = <String, dynamic>{
      'book_id': bookId,
      'author_id': userId,
      'rating': rating,
      if (comment != null) 'comment': comment,
    };
    try {
      await _supabase
          .from('book_reviews')
          .upsert(payload, onConflict: 'book_id,author_id');
      return ReturnResult.ok(message: success, data: await _refresh(bookId));
    } on Exception catch (error) {
      if (!isOfflineError(error)) {
        return ReturnResult.error(errorMessage(error));
      }
      await _db.enqueueMutation(
        type: 'book_review_upsert',
        ownerId: userId,
        bookId: bookId,
        payload: payload,
      );
      return ReturnResult.ok(
        message: 'Saved on this device. It will sync when you are online.',
        data: await _reviewCachedBook(bookId, author, rating, comment),
      );
    }
  }

  Future<ReturnResult<BookModel>> toggleReviewLike(BookReview review) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return const ReturnResult.error('Sign in to like a review.');
    }
    try {
      final likes = _supabase.from('review_likes');
      if (review.isLiked) {
        await likes.delete().eq('review_id', review.id).eq('user_id', userId);
      } else {
        await likes.insert({'review_id': review.id, 'user_id': userId});
      }
      return ReturnResult.ok(data: await _refresh(review.bookId));
    } on Exception catch (error) {
      return ReturnResult.error(errorMessage(error));
    }
  }

  /// Adds a book, or returns the one already in the catalogue.
  Future<ReturnResult<BookModel>> addBook(NewBook book) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return const ReturnResult.error('Sign in to add a book.');
    }
    final title = book.title.trim();
    final author = book.author.trim();
    if (title.isEmpty || author.isEmpty) {
      return const ReturnResult.error('A book needs a title and an author.');
    }
    try {
      final same = await _supabase
          .from('books')
          .select('id')
          .ilike('title', _escapeLike(title))
          .ilike('author', _escapeLike(author))
          .limit(1);
      var id = same.isEmpty ? null : same.first['id'] as String;
      if (id == null) {
        final palette =
            _coverPalettes[title.length % _coverPalettes.length];
        final row = await _supabase
            .from('books')
            .insert({
              'title': title,
              'author': author,
              'description': book.description.trim(),
              'genre': book.genre,
              'language': book.language,
              'pages': book.pages,
              'published_year': book.year,
              'isbn': book.isbn.isEmpty ? null : book.isbn,
              'cover_url': book.coverUrl,
              'tags': <String>[],
              'submitted_by': userId,
              // Lists and listings need access to the book straight away.
              'moderation_status': 'approved',
              'cover_start_color': _databaseColor(palette.$1),
              'cover_end_color': _databaseColor(palette.$2),
              'cover_text_color': _databaseColor(palette.$3),
            })
            .select('id')
            .single();
        id = row['id'] as String;
      }
      return ReturnResult.ok(
        message: '"$title" is in the catalogue.',
        data: await _refresh(id),
      );
    } on Exception catch (error) {
      return ReturnResult.error(errorMessage(error));
    }
  }

  /// Notes and quotes readers chose to share on a book's page.
  Future<List<SharedNote>> fetchSharedNotes(String bookId) async {
    final rows = await _supabase
        .from('reading_notes')
        .select()
        .eq('book_id', bookId)
        .eq('is_shared', true)
        .order('created_at', ascending: false);
    if (rows.isEmpty) return const [];
    final authors = await _supabase
        .from('public_profiles')
        .select('id, full_name')
        .inFilter('id', {for (final row in rows) row['user_id']}.toList());
    final names = {
      for (final row in authors) row['id']: row['full_name'] as String? ?? '',
    };
    return [
      for (final row in rows)
        SharedNote(
          note: ReadingNote.fromRow(row),
          authorId: row['user_id'] as String,
          authorName: names[row['user_id']] ?? '',
        ),
    ];
  }

  Future<BookModel> _refresh(String bookId) async {
    final loaded = await _loadBooks(onlyId: bookId);
    if (loaded.isEmpty) {
      throw StateError('This book is no longer in the catalogue.');
    }
    final index = _db.books.indexWhere((book) => book.id == bookId);
    if (index == -1) {
      _db.books.insert(0, loaded.first);
    } else {
      _db.books[index] = loaded.first;
    }
    await _db.persistAll();
    return loaded.first;
  }

  Future<BookModel?> _reviewCachedBook(
    String bookId,
    UserModel author,
    int rating,
    String? comment,
  ) async {
    final index = _db.books.indexWhere((book) => book.id == bookId);
    if (index == -1) return null;
    final book = _db.books[index];
    final own = book.reviews.where((review) => review.authorId == author.id);
    final updated = withReviews(
      book,
      [
        BookReview(
          id: own.isEmpty ? 'local_$bookId' : own.first.id,
          bookId: bookId,
          authorId: author.id,
          authorName: author.fullName,
          authorInitials: author.initials,
          city: author.city,
          rating: rating,
          comment: comment ?? (own.isEmpty ? '' : own.first.comment),
          timeAgo: 'Just now',
        ),
        ...book.reviews.where((review) => review.authorId != author.id),
      ],
      userId: author.id,
    );
    _db.books[index] = updated;
    await _db.persistAll();
    return updated;
  }

  static String _escapeLike(String value) =>
      value.replaceAllMapped(RegExp(r'[\\%_*]'), (m) => '\\${m[0]}');

  /// PostgreSQL integers are signed, ARGB values are not.
  static int _databaseColor(Color color) => color.toARGB32().toSigned(32);
}
