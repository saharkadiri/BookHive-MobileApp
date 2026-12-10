import 'package:equatable/equatable.dart';

class UserFeedback extends Equatable {
  final String id;
  final String reviewerName;
  final String reviewerInitials;
  final String city;
  final String timeAgo;
  final int rating;
  final String comment;

  const UserFeedback({
    required this.id,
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
      reviewerName: json['reviewerName'] as String? ?? '',
      reviewerInitials: json['reviewerInitials'] as String? ?? 'BH',
      city: json['city'] as String? ?? '',
      timeAgo: json['timeAgo'] as String? ?? '',
      rating: (json['rating'] as num?)?.toInt() ?? 5,
      comment: json['comment'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'reviewerName': reviewerName,
        'reviewerInitials': reviewerInitials,
        'city': city,
        'timeAgo': timeAgo,
        'rating': rating,
        'comment': comment,
      };

  @override
  List<Object?> get props =>
      [id, reviewerName, city, timeAgo, rating, comment];
}

class UserModel extends Equatable {
  final String id;
  final String fullName;
  final String username;
  final String email;
  final String phone;
  final String bio;
  final String city;
  final int memberSinceYear;
  final List<String> favoriteGenres;
  final double sellerRating;
  final int sellerReviewCount;
  final int booksSold;
  final String responseRate;
  final String avgReplyTime;
  final Map<int, int> ratingBreakdown;
  final List<UserFeedback> recentFeedback;
  final int yearlyGoalTarget;
  final int monthlyGoalTarget;

  const UserModel({
    required this.id,
    required this.fullName,
    required this.username,
    required this.email,
    required this.phone,
    this.bio = 'Finding magic between the pages.',
    this.city = 'Algiers',
    this.memberSinceYear = 2023,
    this.favoriteGenres = const ['Literary Fiction', 'Fantasy', 'Historical'],
    this.sellerRating = 4.9,
    this.sellerReviewCount = 28,
    this.booksSold = 12,
    this.responseRate = '98%',
    this.avgReplyTime = '<1 hr',
    this.ratingBreakdown = const {5: 89, 4: 8, 3: 2, 2: 1, 1: 0},
    this.recentFeedback = const [],
    this.yearlyGoalTarget = 24,
    this.monthlyGoalTarget = 3,
  });

  String get firstName => fullName.trim().split(' ').first;

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'BH';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  UserModel copyWith({
    String? fullName,
    String? username,
    String? email,
    String? phone,
    String? bio,
    String? city,
    List<String>? favoriteGenres,
  }) {
    return UserModel(
      id: id,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      bio: bio ?? this.bio,
      city: city ?? this.city,
      memberSinceYear: memberSinceYear,
      favoriteGenres: favoriteGenres ?? this.favoriteGenres,
      sellerRating: sellerRating,
      sellerReviewCount: sellerReviewCount,
      booksSold: booksSold,
      responseRate: responseRate,
      avgReplyTime: avgReplyTime,
      ratingBreakdown: ratingBreakdown,
      recentFeedback: recentFeedback,
      yearlyGoalTarget: yearlyGoalTarget,
      monthlyGoalTarget: monthlyGoalTarget,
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
      id: json['id'] as String? ?? 'u_lina',
      fullName: json['fullName'] as String? ?? 'Lina Noui',
      username: json['username'] as String? ?? 'linareads',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      bio: json['bio'] as String? ?? 'Finding magic between the pages.',
      city: json['city'] as String? ?? 'Algiers',
      memberSinceYear: (json['memberSinceYear'] as num?)?.toInt() ?? 2023,
      favoriteGenres: (json['favoriteGenres'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      sellerRating: (json['sellerRating'] as num?)?.toDouble() ?? 4.9,
      sellerReviewCount: (json['sellerReviewCount'] as num?)?.toInt() ?? 0,
      booksSold: (json['booksSold'] as num?)?.toInt() ?? 0,
      responseRate: json['responseRate'] as String? ?? '98%',
      avgReplyTime: json['avgReplyTime'] as String? ?? '<1 hr',
      ratingBreakdown: breakdown.isEmpty
          ? const {5: 89, 4: 8, 3: 2, 2: 1, 1: 0}
          : breakdown,
      recentFeedback: (json['recentFeedback'] as List<dynamic>? ?? [])
          .map((e) => UserFeedback.fromJson(e as Map<String, dynamic>))
          .toList(),
      yearlyGoalTarget: (json['yearlyGoalTarget'] as num?)?.toInt() ?? 24,
      monthlyGoalTarget: (json['monthlyGoalTarget'] as num?)?.toInt() ?? 3,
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
        'memberSinceYear': memberSinceYear,
        'favoriteGenres': favoriteGenres,
        'sellerRating': sellerRating,
        'sellerReviewCount': sellerReviewCount,
        'booksSold': booksSold,
        'responseRate': responseRate,
        'avgReplyTime': avgReplyTime,
        'ratingBreakdown':
            ratingBreakdown.map((k, v) => MapEntry(k.toString(), v)),
        'recentFeedback': recentFeedback.map((f) => f.toJson()).toList(),
        'yearlyGoalTarget': yearlyGoalTarget,
        'monthlyGoalTarget': monthlyGoalTarget,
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
        memberSinceYear,
        favoriteGenres,
        sellerRating,
        sellerReviewCount,
        booksSold,
      ];
}
