import 'package:equatable/equatable.dart';
import '../utils/formatters.dart';

class UserFeedback extends Equatable {
  final String id;
  final String reviewerId;
  final String reviewerName;
  final String reviewerInitials;
  final String city;
  final String timeAgo;
  final int rating;
  final String comment;

  const UserFeedback({
    required this.id,
    this.reviewerId = '',
    required this.reviewerName,
    required this.reviewerInitials,
    required this.city,
    required this.timeAgo,
    required this.rating,
    required this.comment,
  });

  factory UserFeedback.fromJson(Map<String, dynamic> json) {
    return UserFeedback(
      id: json['id'] as String? ?? '',
      reviewerId: json['reviewerId'] as String? ?? '',
      reviewerName: json['reviewerName'] as String? ?? '',
      reviewerInitials: json['reviewerInitials'] as String? ?? 'BH',
      city: json['city'] as String? ?? '',
      timeAgo: json['timeAgo'] as String? ?? '',
      rating: (json['rating'] as num?)?.toInt() ?? 0,
      comment: json['comment'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'reviewerId': reviewerId,
        'reviewerName': reviewerName,
        'reviewerInitials': reviewerInitials,
        'city': city,
        'timeAgo': timeAgo,
        'rating': rating,
        'comment': comment,
      };

  @override
  List<Object?> get props => [id, reviewerName, city, timeAgo, rating, comment];
}

class UserModel extends Equatable {
  final String id;
  final String fullName;
  final String username;
  final String email;
  final String phone;
  final String bio;
  final String city;
  final String? avatarUrl;
  final int memberSinceYear;
  final List<String> favoriteGenres;
  final double sellerRating;
  final int sellerReviewCount;
  final int booksSold;
  final int booksRead;
  final int? responseRate; // percent of exchange offers answered
  final int? replyMinutes; // average time to answer one
  final Map<int, int> ratingBreakdown;
  final List<UserFeedback> recentFeedback;

  const UserModel({
    required this.id,
    required this.fullName,
    required this.username,
    required this.email,
    required this.phone,
    this.bio = '',
    this.city = '',
    this.avatarUrl,
    this.memberSinceYear = 0,
    this.favoriteGenres = const [],
    this.sellerRating = 0,
    this.sellerReviewCount = 0,
    this.booksSold = 0,
    this.booksRead = 0,
    this.responseRate,
    this.replyMinutes,
    this.ratingBreakdown = const {},
    this.recentFeedback = const [],
  });

  String get firstName => fullName.trim().split(' ').first;

  String get initials => initialsOf(fullName);

  UserModel copyWith({
    String? fullName,
    String? username,
    String? email,
    String? phone,
    String? bio,
    String? city,
    String? avatarUrl,
    List<String>? favoriteGenres,
    Map<int, int>? ratingBreakdown,
    List<UserFeedback>? recentFeedback,
  }) {
    return UserModel(
      id: id,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      bio: bio ?? this.bio,
      city: city ?? this.city,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      memberSinceYear: memberSinceYear,
      favoriteGenres: favoriteGenres ?? this.favoriteGenres,
      sellerRating: sellerRating,
      sellerReviewCount: sellerReviewCount,
      booksSold: booksSold,
      booksRead: booksRead,
      responseRate: responseRate,
      replyMinutes: replyMinutes,
      ratingBreakdown: ratingBreakdown ?? this.ratingBreakdown,
      recentFeedback: recentFeedback ?? this.recentFeedback,
    );
  }

  /// Builds a reader from a `public_profiles` row.
  factory UserModel.fromPublicRow(Map<String, dynamic> row) {
    return UserModel(
      id: row['id'] as String,
      fullName: row['full_name'] as String? ?? '',
      username: row['username'] as String? ?? '',
      email: '',
      phone: '',
      bio: row['bio'] as String? ?? '',
      city: row['city'] as String? ?? '',
      avatarUrl: row['avatar_url'] as String?,
      memberSinceYear:
          DateTime.tryParse(row['created_at'] as String? ?? '')?.year ?? 0,
      favoriteGenres: (row['favorite_genres'] as List<dynamic>? ?? [])
          .map((genre) => genre.toString())
          .toList(),
      sellerRating: (row['seller_rating'] as num?)?.toDouble() ?? 0,
      sellerReviewCount: (row['seller_review_count'] as num?)?.toInt() ?? 0,
      booksSold: (row['books_sold'] as num?)?.toInt() ?? 0,
      booksRead: (row['books_read'] as num?)?.toInt() ?? 0,
      responseRate: (row['response_rate'] as num?)?.toInt(),
      replyMinutes: (row['reply_minutes'] as num?)?.toInt(),
    );
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final rawBreakdown = json['ratingBreakdown'] as Map<String, dynamic>? ?? {};
    final breakdown = <int, int>{};
    for (final entry in rawBreakdown.entries) {
      final k = int.tryParse(entry.key);
      if (k != null) breakdown[k] = (entry.value as num).toInt();
    }
    return UserModel(
      id: json['id'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      username: json['username'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      bio: json['bio'] as String? ?? '',
      city: json['city'] as String? ?? '',
      avatarUrl: json['avatarUrl'] as String?,
      memberSinceYear: (json['memberSinceYear'] as num?)?.toInt() ?? 0,
      favoriteGenres: (json['favoriteGenres'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      sellerRating: (json['sellerRating'] as num?)?.toDouble() ?? 0,
      sellerReviewCount: (json['sellerReviewCount'] as num?)?.toInt() ?? 0,
      booksSold: (json['booksSold'] as num?)?.toInt() ?? 0,
      booksRead: (json['booksRead'] as num?)?.toInt() ?? 0,
      responseRate: (json['responseRate'] as num?)?.toInt(),
      replyMinutes: (json['replyMinutes'] as num?)?.toInt(),
      ratingBreakdown: breakdown,
      recentFeedback: (json['recentFeedback'] as List<dynamic>? ?? [])
          .map((e) => UserFeedback.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'fullName': fullName,
        'username': username,
        'email': email,
        'phone': phone,
        'bio': bio,
        'city': city,
        'avatarUrl': avatarUrl,
        'memberSinceYear': memberSinceYear,
        'favoriteGenres': favoriteGenres,
        'sellerRating': sellerRating,
        'sellerReviewCount': sellerReviewCount,
        'booksSold': booksSold,
        'booksRead': booksRead,
        'responseRate': responseRate,
        'replyMinutes': replyMinutes,
        'ratingBreakdown':
            ratingBreakdown.map((k, v) => MapEntry(k.toString(), v)),
        'recentFeedback': recentFeedback.map((f) => f.toJson()).toList(),
      };

  @override
  List<Object?> get props => [
        id,
        fullName,
        username,
        email,
        phone,
        bio,
        city,
        avatarUrl,
        memberSinceYear,
        favoriteGenres,
        sellerRating,
        sellerReviewCount,
        booksSold,
        booksRead,
        ratingBreakdown,
        recentFeedback,
      ];
}
