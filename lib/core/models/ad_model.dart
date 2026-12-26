import 'package:equatable/equatable.dart';
import 'book_model.dart';

enum AdTarget { listing, store }

enum AdStatus { live, paused, ended, unavailable, blocked }

class AdModel extends Equatable {
  static const maxTitle = 60;
  static const maxBody = 140;
  static const maxLive = 3;

  final String id;
  final String ownerId;
  final String title;
  final String body;
  final AdTarget opens;
  final String? listingId;
  final String? imagePath;
  final String? imageUrl;
  final BookModel? book;
  final DateTime? until;
  final AdStatus status;
  final bool isPaused;

  const AdModel({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.body,
    required this.opens,
    this.listingId,
    this.imagePath,
    this.imageUrl,
    this.book,
    this.until,
    this.status = AdStatus.live,
    this.isPaused = false,
  });

  bool get isRunning => until != null && DateTime.now().isBefore(until!);

  bool get usesPlace =>
      !isPaused &&
      status != AdStatus.blocked &&
      (opens == AdTarget.store || listingId != null);

  @override
  List<Object?> get props => [
        id,
        ownerId,
        title,
        body,
        opens,
        listingId,
        imagePath,
        imageUrl,
        book?.title,
        book?.coverUrl,
        until,
        status,
        isPaused,
      ];
}
