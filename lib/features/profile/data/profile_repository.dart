import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/models/return_result.dart';
import '../../../core/models/user_model.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/network_errors.dart';

class ReaderDetails {
  final UserModel reader;
  final List<String> finishedBookIds;

  const ReaderDetails({required this.reader, required this.finishedBookIds});
}

class ReadingGoals {
  final int yearlyTarget;
  final int monthlyTarget;
  final Map<String, DateTime> bookDeadlines;

  const ReadingGoals({
    required this.yearlyTarget,
    required this.monthlyTarget,
    required this.bookDeadlines,
  });
}

class ProfileRepository {
  final SupabaseClient _supabase;

  ProfileRepository(this._supabase);

  /// The public profile of a reader with shop reviews and finished books.
  Future<ReaderDetails?> fetchReader(String userId) async {
    final [profiles, reviews, finished] = await Future.wait([
      _supabase.from('public_profiles').select().eq('id', userId),
      _supabase
          .from('seller_reviews')
          .select()
          .eq('seller_id', userId)
          .order('created_at', ascending: false),
      _supabase
          .from('public_finished_books')
          .select('book_id')
          .eq('user_id', userId)
          .order('completed_at', ascending: false),
    ]);
    if (profiles.isEmpty) return null;

    final reviewers = reviews.isEmpty
        ? const <Map<String, dynamic>>[]
        : await _supabase
            .from('public_profiles')
            .select('id, full_name, city')
            .inFilter('id', [for (final row in reviews) row['reviewer_id']]);
    final reviewersById = {for (final row in reviewers) row['id']: row};
    final total = reviews.length;

    return ReaderDetails(
      reader: UserModel.fromPublicRow(profiles.first).copyWith(
        ratingBreakdown: {
          for (var star = 1; star <= 5; star++)
            star: total == 0
                ? 0
                : (reviews.where((row) => row['rating'] == star).length *
                        100 /
                        total)
                    .round(),
        },
        recentFeedback: [
          for (final row in reviews)
            _feedback(row, reviewersById[row['reviewer_id']] ?? const {}),
        ],
      ),
      finishedBookIds: [for (final row in finished) row['book_id'] as String],
    );
  }

  UserFeedback _feedback(
    Map<String, dynamic> row,
    Map<String, dynamic> reviewer,
  ) {
    final name = reviewer['full_name'] as String? ?? '';
    return UserFeedback(
      id: row['id'] as String,
      reviewerId: row['reviewer_id'] as String,
      reviewerName: name,
      reviewerInitials: initialsOf(name),
      city: reviewer['city'] as String? ?? '',
      timeAgo: timeAgoLabel(parseDate(row['created_at'])),
      rating: (row['rating'] as num).toInt(),
      comment: row['comment'] as String? ?? '',
    );
  }

  Future<ReturnResult<void>> reviewSeller({
    required String sellerId,
    required int rating,
    required String comment,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return const ReturnResult.error('Sign in to review a seller.');
    }
    try {
      await _supabase.from('seller_reviews').upsert(
        {
          'seller_id': sellerId,
          'reviewer_id': userId,
          'rating': rating,
          'comment': comment.trim(),
        },
        onConflict: 'seller_id,reviewer_id',
      );
      return const ReturnResult.ok(message: 'Thanks for your review!');
    } on Exception catch (error) {
      return ReturnResult.error(errorMessage(error));
    }
  }

  /// Null when the reader has not saved any goal yet.
  Future<ReadingGoals?> fetchGoals(String userId) async {
    final [goals, deadlines] = await Future.wait([
      _supabase.from('reading_goals').select().eq('user_id', userId),
      _supabase.from('book_deadlines').select().eq('user_id', userId),
    ]);
    if (goals.isEmpty && deadlines.isEmpty) return null;
    final targets = goals.firstOrNull;
    return ReadingGoals(
      yearlyTarget: (targets?['yearly_target'] as num?)?.toInt() ?? 0,
      monthlyTarget: (targets?['monthly_target'] as num?)?.toInt() ?? 0,
      bookDeadlines: {
        for (final row in deadlines)
          row['book_id'] as String: DateTime.parse(row['finish_by'] as String),
      },
    );
  }

  Future<void> saveTargets(
    String userId, {
    required int yearly,
    required int monthly,
  }) =>
      _supabase.from('reading_goals').upsert(
        {
          'user_id': userId,
          'yearly_target': yearly,
          'monthly_target': monthly,
        },
        onConflict: 'user_id',
      );

  Future<void> saveDeadline(String userId, String bookId, DateTime date) =>
      _supabase.from('book_deadlines').upsert(
        {
          'user_id': userId,
          'book_id': bookId,
          'finish_by': date.toIso8601String().substring(0, 10),
        },
        onConflict: 'user_id,book_id',
      );

  Future<void> removeDeadline(String userId, String bookId) => _supabase
      .from('book_deadlines')
      .delete()
      .eq('user_id', userId)
      .eq('book_id', bookId);
}
