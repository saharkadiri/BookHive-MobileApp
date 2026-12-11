import 'dart:async';
import 'package:http/http.dart' show ClientException;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/database/db_helper.dart';
import '../../../core/models/book_model.dart';
import '../../../core/models/return_result.dart';
import '../../../core/models/user_model.dart';

class BookRepository {
  final DbHelper _db;
  final SupabaseClient _supabase;

  BookRepository(this._db, this._supabase);

  Future<List<BookModel>> fetchBooks() async {
    await _db.init();
    try {
      final rows = await _supabase
          .from('books')
          .select()
          .eq('moderation_status', 'approved')
          .order('title');
      if (rows.isEmpty) {
        _db.books.clear();
        await _db.persistAll();
        return const [];
      }

      final ids = rows.map((row) => row['id'] as String).toList();
      final reviews = await _supabase
          .from('book_reviews')
          .select()
          .inFilter('book_id', ids)
          .order('created_at', ascending: false);
      final listings = await _supabase
          .from('marketplace_listings')
          .select('book_id, price_da')
          .eq('status', 'active')
          .inFilter('book_id', ids);
      final authorIds =
          reviews.map((row) => row['author_id'] as String).toSet().toList();
      final profiles = authorIds.isEmpty
          ? <Map<String, dynamic>>[]
          : await _supabase
              .from('public_profiles')
              .select('id, full_name, city')
              .inFilter('id', authorIds);
      final profilesById = {
        for (final profile in profiles) profile['id'] as String: profile,
      };
      final reviewsByBook = <String, List<BookReview>>{};
      for (final row in reviews) {
        final profile = profilesById[row['author_id']] ?? const {};
        final review = BookReview(
          id: row['id'] as String,
          bookId: row['book_id'] as String,
          authorName: profile['full_name'] as String? ?? '',
          authorInitials: _initials(profile['full_name'] as String? ?? ''),
          city: profile['city'] as String? ?? '',
          rating: (row['rating'] as num).toInt(),
          comment: row['comment'] as String? ?? '',
          timeAgo: _timeAgo(row['created_at'] as String?),
        );
        reviewsByBook.putIfAbsent(review.bookId, () => []).add(review);
      }
      final pricesByBook = <String, List<int>>{};
      for (final row in listings) {
        final price = (row['price_da'] as num?)?.toInt();
        if (price != null) {
          pricesByBook
              .putIfAbsent(row['book_id'] as String, () => [])
              .add(price);
        }
      }
      final currentUserId = _supabase.auth.currentUser?.id;
      final ownRatings = {
        for (final row in reviews)
          if (row['author_id'] == currentUserId)
            row['book_id'] as String: (row['rating'] as num).toInt(),
      };
      final books = rows.map((row) {
        final bookReviews = reviewsByBook[row['id']] ?? const <BookReview>[];
        final ratings = List<int>.generate(
          bookReviews.length,
          (index) => bookReviews[index].rating,
        );
        final average = ratings.isEmpty
            ? 0.0
            : ratings.reduce((a, b) => a + b) / ratings.length;
        final ratingBreakdown = {
          for (var rating = 1; rating <= 5; rating++)
            rating: ratings.isEmpty
                ? 0
                : ((ratings.where((value) => value == rating).length /
                            ratings.length) *
                        100)
                    .round(),
        };
        final prices = pricesByBook[row['id']] ?? const <int>[];
        return BookModel(
          id: row['id'] as String,
          title: row['title'] as String,
          author: row['author'] as String,
          description: row['description'] as String? ?? '',
          genre: row['genre'] as String? ?? '',
          tags: (row['tags'] as List<dynamic>? ?? [])
              .map((tag) => tag.toString())
              .toList(),
          language: row['language'] as String? ?? '',
          year: (row['published_year'] as num?)?.toInt() ?? 0,
          pages: (row['pages'] as num?)?.toInt() ?? 0,
          averageRating: double.parse(average.toStringAsFixed(1)),
          ratingCount: ratings.length,
          ratingBreakdown: ratingBreakdown,
          userRating: ownRatings[row['id']],
          lowestPriceDa:
              prices.isEmpty ? null : prices.reduce((a, b) => a < b ? a : b),
          coverStartColor: Color(
            (row['cover_start_color'] as num?)?.toInt() ?? 0xFFF6C619,
          ),
          coverEndColor: Color(
            (row['cover_end_color'] as num?)?.toInt() ?? 0xFFD69F10,
          ),
          coverTextColor: Color(
            (row['cover_text_color'] as num?)?.toInt() ?? 0xFFFFFFFF,
          ),
          reviews: bookReviews,
        );
      }).toList();
      _db.books
        ..clear()
        ..addAll(books);
      await _db.persistAll();
      return List.unmodifiable(books);
    } on Exception catch (error) {
      if (error is! ClientException && error is! TimeoutException) rethrow;
      if (_db.books.isNotEmpty) return List.unmodifiable(_db.books);
      rethrow;
    }
  }

  Future<List<UserModel>> fetchReaders() async {
    await _db.init();
    try {
      final rows = await _supabase
          .from('public_profiles')
          .select('id, username, full_name, city')
          .order('full_name');
      final readers = rows.map((row) {
        return UserModel(
          id: row['id'] as String,
          fullName: row['full_name'] as String? ?? '',
          username: row['username'] as String? ?? '',
          email: '',
          phone: '',
          city: row['city'] as String? ?? '',
        );
      }).toList();
      _db.readers
        ..clear()
        ..addAll(readers);
      await _db.persistAll();
      return List.unmodifiable(readers);
    } on Exception catch (error) {
      if (error is! ClientException && error is! TimeoutException) rethrow;
      if (_db.readers.isNotEmpty) return List.unmodifiable(_db.readers);
      rethrow;
    }
  }

  Future<ReturnResult<BookModel>> rateBook({
    required String bookId,
    required int rating,
  }) async {
    if (rating < 1 || rating > 5) {
      return const ReturnResult.error('Rating must be between 1 and 5.');
    }
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return const ReturnResult.error('Sign in to rate a book.');
    }
    final payload = {
      'book_id': bookId,
      'author_id': userId,
      'rating': rating,
      'comment': '',
    };
    try {
      await _supabase
          .from('book_reviews')
          .upsert(payload, onConflict: 'book_id,author_id');
      await fetchBooks();
      final updated = _bookById(bookId);
      if (updated == null) {
        return const ReturnResult.error('Book is not in the approved catalog.');
      }
      return ReturnResult.ok(
          message: 'Saved your $rating-star rating!', data: updated);
    } on PostgrestException catch (error) {
      return ReturnResult.error(error.message);
    } on Exception catch (error) {
      if (error is AuthException) {
        return ReturnResult.error(error.message);
      }
      if (error is! ClientException && error is! TimeoutException) rethrow;
      await _db.enqueueMutation(
        type: 'book_review_upsert',
        bookId: bookId,
        payload: payload,
      );
      return ReturnResult.ok(
        message: 'Rating saved on this device. Sync will retry: $error',
        data: await _updateCachedRating(bookId, rating),
      );
    }
  }

  Future<ReturnResult<BookModel>> addComment({
    required String bookId,
    required UserModel author,
    required int rating,
    required String comment,
  }) async {
    if (rating < 1 || rating > 5) {
      return const ReturnResult.error('Rating must be between 1 and 5.');
    }
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return const ReturnResult.error('Sign in to review a book.');
    }
    final payload = {
      'book_id': bookId,
      'author_id': userId,
      'rating': rating,
      'comment': comment.trim(),
    };
    try {
      await _supabase
          .from('book_reviews')
          .upsert(payload, onConflict: 'book_id,author_id');
      await fetchBooks();
      final updated = _bookById(bookId);
      if (updated == null) {
        return const ReturnResult.error('Book is not in the approved catalog.');
      }
      return ReturnResult.ok(message: 'Review posted!', data: updated);
    } on PostgrestException catch (error) {
      return ReturnResult.error(error.message);
    } on Exception catch (error) {
      if (error is AuthException) {
        return ReturnResult.error(error.message);
      }
      if (error is! ClientException && error is! TimeoutException) rethrow;
      await _db.enqueueMutation(
        type: 'book_review_upsert',
        bookId: bookId,
        payload: payload,
      );
      final updated =
          await _updateCachedReview(bookId, author, rating, comment);
      return ReturnResult.ok(
        message: 'Review saved on this device. Sync will retry: $error',
        data: updated,
      );
    }
  }

  BookModel? _bookById(String bookId) {
    for (final book in _db.books) {
      if (book.id == bookId) return book;
    }
    return null;
  }

  Future<BookModel?> _updateCachedRating(String bookId, int rating) async {
    final index = _db.books.indexWhere((book) => book.id == bookId);
    if (index == -1) return null;
    final book = _db.books[index];
    final existing = book.userRating;
    final count = existing == null ? book.ratingCount + 1 : book.ratingCount;
    final total =
        book.averageRating * book.ratingCount - (existing ?? 0) + rating;
    final updated = book.copyWith(
      userRating: rating,
      ratingCount: count,
      averageRating: count == 0 ? 0 : total / count,
    );
    _db.books[index] = updated;
    await _db.persistAll();
    return updated;
  }

  Future<BookModel?> _updateCachedReview(
    String bookId,
    UserModel author,
    int rating,
    String comment,
  ) async {
    final index = _db.books.indexWhere((book) => book.id == bookId);
    if (index == -1) return null;
    final book = _db.books[index];
    final review = BookReview(
      id: 'local_${DateTime.now().microsecondsSinceEpoch}',
      bookId: bookId,
      authorName: author.fullName,
      authorInitials: author.initials,
      city: author.city,
      rating: rating,
      comment: comment.trim(),
      timeAgo: 'Just now',
    );
    final updated = book.copyWith(
      userRating: rating,
      reviews: [review, ...book.reviews],
    );
    _db.books[index] = updated;
    await _db.persistAll();
    return updated;
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'BH';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String _timeAgo(String? value) {
    final createdAt = DateTime.tryParse(value ?? '');
    if (createdAt == null) return '';
    final age = DateTime.now().difference(createdAt);
    if (age.inDays >= 1) return '${age.inDays} days ago';
    if (age.inHours >= 1) return '${age.inHours} hours ago';
    if (age.inMinutes >= 1) return '${age.inMinutes} minutes ago';
    return 'Just now';
  }
}
