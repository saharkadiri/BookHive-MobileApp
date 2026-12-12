import 'package:equatable/equatable.dart';

enum NotificationType {
  exchangeAccepted,
  exchangeProposal,
  listingSaved,
  reviewLiked,
  postLiked,
}

class NotificationModel extends Equatable {
  final String id;
  final NotificationType type;
  final String groupLabel; // TODAY / YESTERDAY
  final String actorInitials;
  final String actorName;
  final String bodyPrefix;
  final String? primaryBold;
  final String? middleText;
  final String? secondaryBold;
  final String? bodySuffix;
  final String? categoryTag; // CONTACT / PROPOSAL
  final String? actionLabel;
  final String? contactPhone;
  final String? timeAgo;
  final String? targetBookId;
  final String? targetListingId;
  final String? targetPostId;
  final String? proposalNote;
  final bool isRead;

  const NotificationModel({
    required this.id,
    required this.type,
    required this.groupLabel,
    required this.actorInitials,
    required this.actorName,
    required this.bodyPrefix,
    this.primaryBold,
    this.middleText,
    this.secondaryBold,
    this.bodySuffix,
    this.categoryTag,
    this.actionLabel,
    this.contactPhone,
    this.timeAgo,
    this.targetBookId,
    this.targetListingId,
    this.targetPostId,
    this.proposalNote,
    this.isRead = false,
  });

  NotificationModel copyWith({bool? isRead}) {
    return NotificationModel(
      id: id,
      type: type,
      groupLabel: groupLabel,
      actorInitials: actorInitials,
      actorName: actorName,
      bodyPrefix: bodyPrefix,
      primaryBold: primaryBold,
      middleText: middleText,
      secondaryBold: secondaryBold,
      bodySuffix: bodySuffix,
      categoryTag: categoryTag,
      actionLabel: actionLabel,
      contactPhone: contactPhone,
      timeAgo: timeAgo,
      targetBookId: targetBookId,
      targetListingId: targetListingId,
      targetPostId: targetPostId,
      proposalNote: proposalNote,
      isRead: isRead ?? this.isRead,
    );
  }

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    final rawType = json['type'] as String;
    return NotificationModel(
      id: json['id'] as String,
      type: NotificationType.values.firstWhere(
        (t) => t.name == rawType,
      ),
      groupLabel: json['groupLabel'] as String? ?? '',
      actorInitials: json['actorInitials'] as String? ?? 'BH',
      actorName: json['actorName'] as String? ?? '',
      bodyPrefix: json['bodyPrefix'] as String? ?? '',
      primaryBold: json['primaryBold'] as String?,
      middleText: json['middleText'] as String?,
      secondaryBold: json['secondaryBold'] as String?,
      bodySuffix: json['bodySuffix'] as String?,
      categoryTag: json['categoryTag'] as String?,
      actionLabel: json['actionLabel'] as String?,
      contactPhone: json['contactPhone'] as String?,
      timeAgo: json['timeAgo'] as String?,
      targetBookId: json['targetBookId'] as String?,
      targetListingId: json['targetListingId'] as String?,
      targetPostId: json['targetPostId'] as String?,
      proposalNote: json['proposalNote'] as String?,
      isRead: json['isRead'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'groupLabel': groupLabel,
        'actorInitials': actorInitials,
        'actorName': actorName,
        'bodyPrefix': bodyPrefix,
        'primaryBold': primaryBold,
        'middleText': middleText,
        'secondaryBold': secondaryBold,
        'bodySuffix': bodySuffix,
        'categoryTag': categoryTag,
        'actionLabel': actionLabel,
        'contactPhone': contactPhone,
        'timeAgo': timeAgo,
        'targetBookId': targetBookId,
        'targetListingId': targetListingId,
        'targetPostId': targetPostId,
        'proposalNote': proposalNote,
        'isRead': isRead,
      };

  @override
  List<Object?> get props => [id, type, groupLabel, isRead];
}
