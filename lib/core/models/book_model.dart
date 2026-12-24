import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

class BookReview extends Equatable {
  final String id;
  final String bookId;
  final String authorId;
  final String authorName;
  final String authorInitials;
  final String city;
  final int rating;
  final String comment;
  final String timeAgo;
  final int likesCount;
  final bool isLiked;

  const BookReview({
    required this.id,
    required this.bookId,
    this.authorId = '',
    required this.authorName,
    required this.authorInitials,
    required this.city,
    required this.rating,
    required this.comment,
    required this.timeAgo,
    this.likesCount = 0,
    this.isLiked = false,
  });

  BookReview copyWith({int? likesCount, bool? isLiked}) {
    return BookReview(
      id: id,
      bookId: bookId,
      authorId: authorId,
      authorName: authorName,
      authorInitials: authorInitials,
      city: city,
      rating: rating,
      comment: comment,
      timeAgo: timeAgo,
      likesCount: likesCount ?? this.likesCount,
      isLiked: isLiked ?? this.isLiked,
    );
  }

  factory BookReview.fromJson(Map<String, dynamic> json) {
    return BookReview(
      id: json['id'] as String? ?? '',
      bookId: json['bookId'] as String? ?? '',
      authorId: json['authorId'] as String? ?? '',
      authorName: json['authorName'] as String? ?? '',
      authorInitials: json['authorInitials'] as String? ?? 'BH',
      city: json['city'] as String? ?? '',
      rating: (json['rating'] as num?)?.toInt() ?? 0,
      comment: json['comment'] as String? ?? '',
      timeAgo: json['timeAgo'] as String? ?? '',
      likesCount: (json['likesCount'] as num?)?.toInt() ?? 0,
      isLiked: json['isLiked'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'bookId': bookId,
        'authorId': authorId,
        'authorName': authorName,
        'authorInitials': authorInitials,
        'city': city,
        'rating': rating,
        'comment': comment,
        'timeAgo': timeAgo,
        'likesCount': likesCount,
        'isLiked': isLiked,
      };

  @override
  List<Object?> get props => [
        id,
        bookId,
        authorName,
        rating,
        comment,
        timeAgo,
        likesCount,
        isLiked,
      ];
}

enum BookBadge { mostLoved, forSale }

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
  final String? coverUrl;
  final String isbn;
  final DateTime? addedAt;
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
    this.language = '',
    required this.year,
    required this.pages,
    required this.averageRating,
    required this.ratingCount,
    this.ratingBreakdown = const {},
    this.lowestPriceDa,
    this.coverUrl,
    this.isbn = '',
    this.addedAt,
    required this.coverStartColor,
    required this.coverEndColor,
    this.coverTextColor = Colors.white,
    this.coverTopLabel = '',
    this.userRating,
    this.reviews = const [],
  });

  BookBadge? get badge {
    if (averageRating >= 4.5 && ratingCount >= 3) return BookBadge.mostLoved;
    if (lowestPriceDa != null) return BookBadge.forSale;
    return null;
  }

  BookModel copyWith({
    Map<int, int>? ratingBreakdown,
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
      ratingBreakdown: ratingBreakdown ?? this.ratingBreakdown,
      lowestPriceDa: lowestPriceDa ?? this.lowestPriceDa,
      coverUrl: coverUrl,
      isbn: isbn,
      addedAt: addedAt,
      coverStartColor: coverStartColor,
      coverEndColor: coverEndColor,
      coverTextColor: coverTextColor,
      coverTopLabel: coverTopLabel,
      userRating: userRating ?? this.userRating,
      reviews: reviews ?? this.reviews,
    );
  }

  /// Builds a book from a `books` row, without its ratings.
  factory BookModel.fromRow(Map<String, dynamic> row) {
    Color color(String column, int fallback) =>
        Color(((row[column] as num?)?.toInt() ?? fallback) & 0xFFFFFFFF);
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
      averageRating: 0,
      ratingCount: 0,
      coverUrl: row['cover_url'] as String?,
      isbn: row['isbn'] as String? ?? '',
      addedAt: DateTime.tryParse(row['created_at'] as String? ?? ''),
      coverStartColor: color('cover_start_color', 0xFFF6C619),
      coverEndColor: color('cover_end_color', 0xFFD69F10),
      coverTextColor: color('cover_text_color', 0xFFFFFFFF),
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
      genre: json['genre'] as String? ?? '',
      tags: (json['tags'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      language: json['language'] as String? ?? '',
      year: (json['year'] as num?)?.toInt() ?? 0,
      pages: (json['pages'] as num?)?.toInt() ?? 0,
      averageRating: (json['averageRating'] as num?)?.toDouble() ?? 0,
      ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
      ratingBreakdown: breakdown,
      lowestPriceDa: (json['lowestPriceDa'] as num?)?.toInt(),
      coverUrl: json['coverUrl'] as String?,
      isbn: json['isbn'] as String? ?? '',
      addedAt: DateTime.tryParse(json['addedAt'] as String? ?? ''),
      coverStartColor:
          Color((json['coverStartColor'] as num?)?.toInt() ?? 0xFFF6C619),
      coverEndColor:
          Color((json['coverEndColor'] as num?)?.toInt() ?? 0xFFD69F10),
      coverTextColor:
          Color((json['coverTextColor'] as num?)?.toInt() ?? 0xFFFFFFFF),
      coverTopLabel: json['coverTopLabel'] as String? ?? '',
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
        'coverUrl': coverUrl,
        'isbn': isbn,
        'addedAt': addedAt?.toIso8601String(),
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
        pages,
        coverUrl,
        averageRating,
        ratingCount,
        userRating,
        lowestPriceDa,
        reviews,
      ];
}
