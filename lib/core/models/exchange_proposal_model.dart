import 'package:equatable/equatable.dart';
import 'book_model.dart';

enum ExchangeStatus { pending, accepted, declined, cancelled }

/// An offer to swap the offered book for the listed [wantedBook].
class ExchangeProposalModel extends Equatable {
  final String id;
  final String listingId;
  final String ownerId;
  final String ownerName;
  final String proposerId;
  final String proposerName;
  final BookModel wantedBook;
  final String wantedCondition;
  final String wantedFormat;

  /// Null when an offer of an older version only had a typed title, or when the
  /// book is no longer in the catalogue.
  final BookModel? offeredBook;

  /// Empty when neither the book nor a typed title is known.
  final String offeredTitle;
  final String offeredCondition;
  final String offeredFormat;
  final String message;
  final String handover;
  final ExchangeStatus status;
  final DateTime createdAt;

  const ExchangeProposalModel({
    required this.id,
    required this.listingId,
    required this.ownerId,
    required this.ownerName,
    required this.proposerId,
    required this.proposerName,
    required this.wantedBook,
    this.wantedCondition = '',
    this.wantedFormat = '',
    this.offeredBook,
    this.offeredTitle = '',
    this.offeredCondition = '',
    this.offeredFormat = '',
    this.message = '',
    this.handover = '',
    this.status = ExchangeStatus.pending,
    required this.createdAt,
  });

  bool get isPending => status == ExchangeStatus.pending;

  @override
  List<Object?> get props =>
      [id, status, message, handover, offeredBook?.id, offeredTitle];
}
