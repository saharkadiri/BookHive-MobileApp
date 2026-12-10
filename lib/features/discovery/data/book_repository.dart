import '../../../core/database/db_helper.dart';
import '../../../core/models/book_model.dart';
import '../../../core/models/return_result.dart';
import '../../../core/models/user_model.dart';
import '../../../core/services/api_client.dart';

/// Repository managing catalog books, ratings, reviews, and reader profiles.
class BookRepository {
  final DbHelper _db;
  final ApiClient _api;

  BookRepository(this._db, this._api);

  Future<List<BookModel>> fetchBooks() async {
    await _db.init();
    try {
      final res = await _api.getJson('/api/books');
      final remote = (res['books'] as List<dynamic>)
          .map((e) => BookModel.fromJson(e as Map<String, dynamic>))
          .toList();
      if (remote.isNotEmpty) {
        _db.books
          ..clear()
          ..addAll(remote);
        await _db.persistAll();
      }
    } catch (_) {
      // Offline-first: return local SQLite/cached books
    }
    return List.unmodifiable(_db.books);
  }

  Future<List<UserModel>> fetchReaders() async {
    await _db.init();
    try {
      final res = await _api.getJson('/api/readers');
      final remote = (res['readers'] as List<dynamic>)
          .map((e) => UserModel.fromJson(e as Map<String, dynamic>))
          .toList();
      if (remote.isNotEmpty) {
        _db.readers
          ..clear()
          ..addAll(remote);
        await _db.persistAll();
      }
    } catch (_) {}
    return List.unmodifiable(_db.readers);
  }

  Future<ReturnResult<BookModel>> rateBook({
    required String bookId,
    required int rating,
  }) async {
    final idx = _db.books.indexWhere((b) => b.id == bookId);
    if (idx == -1) return const ReturnResult.error('Book not found.');
    final book = _db.books[idx];
    final hadRating = book.userRating != null;
    final newCount = hadRating ? book.ratingCount : book.ratingCount + 1;
    final totalScore = (book.averageRating * book.ratingCount) -
        (book.userRating ?? 0) +
        rating;
    final localUpdated = book.copyWith(
      userRating: rating,
      ratingCount: newCount,
      averageRating: double.parse((totalScore / newCount).toStringAsFixed(1)),
    );
    _db.books[idx] = localUpdated;
    await _db.persistAll();

    try {
      final res =
          await _api.postJson('/api/books/$bookId/rate', {'rating': rating});
      final synced = BookModel.fromJson(res['book'] as Map<String, dynamic>);
      _db.books[idx] = synced;
      await _db.persistAll();
      return ReturnResult.ok(
        message: 'Saved your $rating-star rating!',
        data: synced,
      );
    } catch (_) {
      return ReturnResult.ok(
        message: 'Saved your $rating-star rating locally!',
        data: localUpdated,
      );
    }
  }

  Future<ReturnResult<BookModel>> addComment({
    required String bookId,
    required UserModel author,
    required int rating,
    required String comment,
  }) async {
    final idx = _db.books.indexWhere((b) => b.id == bookId);
    if (idx == -1) return const ReturnResult.error('Book not found.');
    final book = _db.books[idx];
    final review = BookReview(
      id: 'rev_${DateTime.now().millisecondsSinceEpoch}',
      bookId: bookId,
      authorName: author.fullName,
      authorInitials: author.initials,
      city: author.city,
      rating: rating,
      comment: comment.trim(),
      timeAgo: 'Just now',
    );
    final localUpdated = book.copyWith(
      userRating: rating,
      reviews: [review, ...book.reviews],
    );
    _db.books[idx] = localUpdated;
    await _db.persistAll();

    try {
      final res = await _api.postJson('/api/books/$bookId/reviews', {
        'authorName': author.fullName,
        'authorInitials': author.initials,
        'city': author.city,
        'rating': rating,
        'comment': comment.trim(),
      });
      final synced = BookModel.fromJson(res['book'] as Map<String, dynamic>);
      _db.books[idx] = synced;
      await _db.persistAll();
      return ReturnResult.ok(message: 'Review posted!', data: synced);
    } catch (_) {
      return ReturnResult.ok(
        message: 'Review saved locally!',
        data: localUpdated,
      );
    }
  }
}
