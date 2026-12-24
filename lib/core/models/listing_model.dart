import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import '../utils/formatters.dart';

enum ListingType { sale, exchange }

enum ListingStatus { available, reserved, sold }

class StoreListingModel extends Equatable {
  final String id;
  final String bookId;
  final String title;
  final String author;
  final String description;
  final String genre;
  final String condition;
  final String format;
  final String language;
  final ListingType type;
  final ListingStatus status;
  final int? priceDa; // null for exchange listings
  final String? exchangeNote; // e.g., "Looking for fantasy"
  final String sellerId;
  final String sellerName;
  final String sellerUsername;
  final String sellerCity;
  final String sellerPhone;
  final double sellerRating;
  final int sellerReviewCount;
  final String? sellerAvatarUrl;
  final String? photoUrl;
  final String? coverUrl;
  final bool isSaved;
  final bool isBoosted; // seller has Premium Plus
  final bool isSponsored; // seller has the Advertising package
  final Color coverStartColor;
  final Color coverEndColor;
  final Color coverTextColor;

  const StoreListingModel({
    required this.id,
    required this.bookId,
    required this.title,
    required this.author,
    required this.description,
    required this.genre,
    required this.condition,
    this.format = '',
    this.language = '',
    required this.type,
    this.status = ListingStatus.available,
    this.priceDa,
    this.exchangeNote,
    required this.sellerId,
    required this.sellerName,
    required this.sellerUsername,
    required this.sellerCity,
    required this.sellerPhone,
    this.sellerRating = 0,
    this.sellerReviewCount = 0,
    this.sellerAvatarUrl,
    this.photoUrl,
    this.coverUrl,
    this.isSaved = false,
    this.isBoosted = false,
    this.isSponsored = false,
    required this.coverStartColor,
    required this.coverEndColor,
    this.coverTextColor = Colors.white,
  });

  bool get isForSale => type == ListingType.sale;
  bool get isForExchange => type == ListingType.exchange;

  String get sellerInitials => initialsOf(sellerName);

  String get sellerFirstName => sellerName.trim().split(RegExp(r'\s+')).first;

  /// The seller's own photo when there is one, else the catalogue cover.
  String? get imageUrl => (photoUrl?.isNotEmpty ?? false) ? photoUrl : coverUrl;

  String get formattedPrice {
    if (priceDa != null) return formatDa(priceDa!);
    final note = exchangeNote?.trim() ?? '';
    return note.isEmpty ? 'Open to a book swap' : note;
  }

  StoreListingModel copyWith({
    String? title,
    String? author,
    String? description,
    String? genre,
    String? condition,
    int? priceDa,
    String? exchangeNote,
    ListingStatus? status,
    String? photoUrl,
    bool? isSaved,
  }) {
    return StoreListingModel(
      id: id,
      bookId: bookId,
      title: title ?? this.title,
      author: author ?? this.author,
      description: description ?? this.description,
      genre: genre ?? this.genre,
      condition: condition ?? this.condition,
      format: format,
      language: language,
      type: type,
      status: status ?? this.status,
      priceDa: priceDa ?? this.priceDa,
      exchangeNote: exchangeNote ?? this.exchangeNote,
      sellerId: sellerId,
      sellerName: sellerName,
      sellerUsername: sellerUsername,
      sellerCity: sellerCity,
      sellerPhone: sellerPhone,
      sellerRating: sellerRating,
      sellerReviewCount: sellerReviewCount,
      sellerAvatarUrl: sellerAvatarUrl,
      photoUrl: photoUrl ?? this.photoUrl,
      coverUrl: coverUrl,
      isSaved: isSaved ?? this.isSaved,
      isBoosted: isBoosted,
      isSponsored: isSponsored,
      coverStartColor: coverStartColor,
      coverEndColor: coverEndColor,
      coverTextColor: coverTextColor,
    );
  }

  factory StoreListingModel.fromJson(Map<String, dynamic> json) {
    final rawType = json['type'] as String;
    final rawStatus = json['status'] as String;
    return StoreListingModel(
      id: json['id'] as String,
      bookId: json['bookId'] as String? ?? '',
      title: json['title'] as String,
      author: json['author'] as String,
      description: json['description'] as String? ?? '',
      genre: json['genre'] as String? ?? '',
      condition: json['condition'] as String? ?? '',
      format: json['format'] as String? ?? '',
      language: json['language'] as String? ?? '',
      type: ListingType.values.firstWhere(
        (t) => t.name == rawType,
      ),
      status: ListingStatus.values.firstWhere(
        (s) => s.name == rawStatus,
      ),
      priceDa: (json['priceDa'] as num?)?.toInt(),
      exchangeNote: json['exchangeNote'] as String?,
      sellerId: json['sellerId'] as String? ?? '',
      sellerName: json['sellerName'] as String? ?? '',
      sellerUsername: json['sellerUsername'] as String? ?? '',
      sellerCity: json['sellerCity'] as String? ?? '',
      sellerPhone: json['sellerPhone'] as String? ?? '',
      sellerRating: (json['sellerRating'] as num?)?.toDouble() ?? 0,
      sellerReviewCount: (json['sellerReviewCount'] as num?)?.toInt() ?? 0,
      sellerAvatarUrl: json['sellerAvatarUrl'] as String?,
      photoUrl: json['photoUrl'] as String?,
      coverUrl: json['coverUrl'] as String?,
      isSaved: json['isSaved'] as bool? ?? false,
      isBoosted: json['isBoosted'] as bool? ?? false,
      isSponsored: json['isSponsored'] as bool? ?? false,
      coverStartColor:
          Color((json['coverStartColor'] as num?)?.toInt() ?? 0xFFD9958F),
      coverEndColor:
          Color((json['coverEndColor'] as num?)?.toInt() ?? 0xFFB56B65),
      coverTextColor:
          Color((json['coverTextColor'] as num?)?.toInt() ?? 0xFFFFFFFF),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'bookId': bookId,
        'title': title,
        'author': author,
        'description': description,
        'genre': genre,
        'condition': condition,
        'format': format,
        'language': language,
        'type': type.name,
        'status': status.name,
        'priceDa': priceDa,
        'exchangeNote': exchangeNote,
        'sellerId': sellerId,
        'sellerName': sellerName,
        'sellerUsername': sellerUsername,
        'sellerCity': sellerCity,
        'sellerPhone': sellerPhone,
        'sellerRating': sellerRating,
        'sellerReviewCount': sellerReviewCount,
        'sellerAvatarUrl': sellerAvatarUrl,
        'photoUrl': photoUrl,
        'coverUrl': coverUrl,
        'isSaved': isSaved,
        'isBoosted': isBoosted,
        'isSponsored': isSponsored,
        'coverStartColor': coverStartColor.toARGB32(),
        'coverEndColor': coverEndColor.toARGB32(),
        'coverTextColor': coverTextColor.toARGB32(),
      };

  @override
  List<Object?> get props => [
        id,
        bookId,
        title,
        author,
        description,
        genre,
        condition,
        type,
        status,
        priceDa,
        exchangeNote,
        sellerId,
        sellerPhone,
        photoUrl,
        isSaved,
      ];
}
