import 'package:equatable/equatable.dart';

enum NotificationType {
  exchangeAccepted,
  exchangeProposal,
  exchangeDeclined,
  listingSaved,
  reviewLiked,
  postLiked,
  postCommented,
  bookCommented,
  wishlistForSale,
  readingReminder,
  sellerReviewed,
  packageActivated,
}

class NotificationModel extends Equatable {
  final String id;
  final NotificationType type;
  final DateTime createdAt;
  final String actorName;
  final String? primaryBold;
  final String? secondaryBold;
  final String? contactPhone;
  final String? targetBookId;
  final String? targetListingId;
  final String? targetPostId;
  final String? targetProposalId;
  final bool isRead;

  const NotificationModel({
    required this.id,
    required this.type,
    required this.createdAt,
    this.actorName = '',
    this.primaryBold,
    this.secondaryBold,
    this.contactPhone,
    this.targetBookId,
    this.targetListingId,
    this.targetPostId,
    this.targetProposalId,
    this.isRead = false,
  });

  NotificationModel copyWith({bool? isRead}) {
    return NotificationModel(
      id: id,
      type: type,
      createdAt: createdAt,
      actorName: actorName,
      primaryBold: primaryBold,
      secondaryBold: secondaryBold,
      contactPhone: contactPhone,
      targetBookId: targetBookId,
      targetListingId: targetListingId,
      targetPostId: targetPostId,
      targetProposalId: targetProposalId,
      isRead: isRead ?? this.isRead,
    );
  }

  /// Null for a type this version of the app does not know.
  static NotificationModel? fromRow(Map<String, dynamic> row) {
    final type = NotificationType.values.asNameMap()[row['type']];
    if (type == null) return null;
    return NotificationModel(
      id: row['id'] as String,
      type: type,
      createdAt: DateTime.tryParse(row['created_at']?.toString() ?? '')
              ?.toLocal() ??
          DateTime.now(),
      actorName: row['actor_name'] as String? ?? '',
      primaryBold: row['primary_bold'] as String?,
      secondaryBold: row['secondary_bold'] as String?,
      contactPhone: row['contact_phone'] as String?,
      targetBookId: row['target_book_id'] as String?,
      targetListingId: row['target_listing_id'] as String?,
      targetPostId: row['target_post_id'] as String?,
      targetProposalId: row['target_proposal_id'] as String?,
      isRead: row['is_read'] as bool? ?? false,
    );
  }

  /// Uses the column names, so the cached copy reads back with [fromRow].
  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'created_at': createdAt.toUtc().toIso8601String(),
        'actor_name': actorName,
        'primary_bold': primaryBold,
        'secondary_bold': secondaryBold,
        'contact_phone': contactPhone,
        'target_book_id': targetBookId,
        'target_listing_id': targetListingId,
        'target_post_id': targetPostId,
        'target_proposal_id': targetProposalId,
        'is_read': isRead,
      };

  @override
  List<Object?> get props => [id, type, createdAt, isRead, secondaryBold];
}
