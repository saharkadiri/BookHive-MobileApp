import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

class BookReview extends Equatable {
  final String id;
  final String bookId;
  final String authorName;
  final String authorInitials;
  final String city;
  final int rating;
  final String comment;
  final String timeAgo;

  const BookReview({
    required this.id,
    required this.bookId,
    required this.authorName,
    required this.authorInitials,
    required this.city,
    required this.rating,
    required this.comment,
    required this.timeAgo,
  });

  factory BookReview.fromJson(Map<String, dynamic> json) {
    return BookReview(
      id: json['id'] as String? ?? '',
      bookId: json['bookId'] as String? ?? '',
      authorName: json['authorName'] as String? ?? '',
      authorInitials: json['authorInitials'] as String? ?? 'BH',
      city: json['city'] as String? ?? '',
      rating: (json['rating'] as num?)?.toInt() ?? 5,
      comment: json['comment'] as String? ?? '',
      timeAgo: json['timeAgo'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'bookId': bookId,
        'authorName': authorName,
        'authorInitials': authorInitials,
        'city': city,
        'rating': rating,
        'comment': comment,
        'timeAgo': timeAgo,
      };

  @override
  List<Object?> get props =>
      [id, bookId, authorName, rating, comment, timeAgo];
}

class BookModel extends Equatable {
  final String id;
  final String title;
  final String author;
  final String description;
  final String genre;
  final List<String> tags;
  final String language;
  final int year;
  final int pages;
  final double averageRating;
  final int ratingCount;
  final Map<int, int> ratingBreakdown; // 5..1 percentages
  final int? lowestPriceDa;
  final String? badgeText; // e.g., MOST LOVED, FOR SALE
  final Color coverStartColor;
  final Color coverEndColor;
  final Color coverTextColor;
  final String coverTopLabel;
  final int? userRating;
  final List<BookReview> reviews;

  const BookModel({
    required this.id,
    required this.title,
    required this.author,
    required this.description,
    required this.genre,
    this.tags = const [],
    this.language = 'English',
    required this.year,
    required this.pages,
    required this.averageRating,
    required this.ratingCount,
    this.ratingBreakdown = const {5: 52, 4: 31, 3: 12, 2: 4, 1: 1},
    this.lowestPriceDa,
    this.badgeText,
    required this.coverStartColor,
    required this.coverEndColor,
    this.coverTextColor = Colors.white,
    this.coverTopLabel = 'A NOVEL',
    this.userRating,
    this.reviews = const [],
  });

  BookModel copyWith({
    double? averageRating,
    int? ratingCount,
    int? userRating,
    List<BookReview>? reviews,
    int? lowestPriceDa,
  }) {
    return BookModel(
      id: id,
      title: title,
      author: author,
      description: description,
      genre: genre,
      tags: tags,
      language: language,
      year: year,
      pages: pages,
      averageRating: averageRating ?? this.averageRating,
      ratingCount: ratingCount ?? this.ratingCount,
      ratingBreakdown: ratingBreakdown,
      lowestPriceDa: lowestPriceDa ?? this.lowestPriceDa,
      badgeText: badgeText,
      coverStartColor: coverStartColor,
      coverEndColor: coverEndColor,
      coverTextColor: coverTextColor,
      coverTopLabel: coverTopLabel,
      userRating: userRating ?? this.userRating,
      reviews: reviews ?? this.reviews,
    );
  }

  factory BookModel.fromJson(Map<String, dynamic> json) {
    final rawBreakdown = json['ratingBreakdown'] as Map<String, dynamic>? ?? {};
    final breakdown = <int, int>{};
    for (final entry in rawBreakdown.entries) {
      final k = int.tryParse(entry.key);
      if (k != null) breakdown[k] = (entry.value as num).toInt();
    }
    return BookModel(
      id: json['id'] as String,
      title: json['title'] as String,
      author: json['author'] as String,
      description: json['description'] as String? ?? '',
      genre: json['genre'] as String? ?? 'Fiction',
      tags: (json['tags'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      language: json['language'] as String? ?? 'English',
      year: (json['year'] as num?)?.toInt() ?? 2023,
      pages: (json['pages'] as num?)?.toInt() ?? 300,
      averageRating: (json['averageRating'] as num?)?.toDouble() ?? 4.0,
      ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
      ratingBreakdown: breakdown.isEmpty
          ? const {5: 52, 4: 31, 3: 12, 2: 4, 1: 1}
          : breakdown,
      lowestPriceDa: (json['lowestPriceDa'] as num?)?.toInt(),
      badgeText: json['badgeText'] as String?,
      coverStartColor: Color((json['coverStartColor'] as num?)?.toInt() ?? 0xFFF6C619),
      coverEndColor: Color((json['coverEndColor'] as num?)?.toInt() ?? 0xFFD69F10),
      coverTextColor: Color((json['coverTextColor'] as num?)?.toInt() ?? 0xFFFFFFFF),
      coverTopLabel: json['coverTopLabel'] as String? ?? 'A NOVEL',
      userRating: (json['userRating'] as num?)?.toInt(),
      reviews: (json['reviews'] as List<dynamic>? ?? [])
          .map((e) => BookReview.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'author': author,
        'description': description,
        'genre': genre,
        'tags': tags,
        'language': language,
        'year': year,
        'pages': pages,
        'averageRating': averageRating,
        'ratingCount': ratingCount,
        'ratingBreakdown':
            ratingBreakdown.map((k, v) => MapEntry(k.toString(), v)),
        'lowestPriceDa': lowestPriceDa,
        'badgeText': badgeText,
        'coverStartColor': coverStartColor.toARGB32(),
        'coverEndColor': coverEndColor.toARGB32(),
        'coverTextColor': coverTextColor.toARGB32(),
        'coverTopLabel': coverTopLabel,
        'userRating': userRating,
        'reviews': reviews.map((r) => r.toJson()).toList(),
      };

  @override
  List<Object?> get props => [
        id,
        title,
        author,
        genre,
        averageRating,
        ratingCount,
        userRating,
        reviews,
      ];
}
