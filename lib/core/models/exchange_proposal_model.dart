import 'package:equatable/equatable.dart';
import 'book_model.dart';

enum ExchangeStatus { pending, accepted, declined, cancelled }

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

  final BookModel? offeredBook;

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
