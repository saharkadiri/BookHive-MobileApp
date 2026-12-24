import '../../../core/models/notification_model.dart';
import '../../../core/router/app_routes.dart';

/// The page an alert opens.
String? notificationTarget(NotificationModel item) => switch (item.type) {
      NotificationType.exchangeProposal ||
      NotificationType.exchangeAccepted ||
      NotificationType.exchangeDeclined =>
        item.targetProposalId == null
            ? AppRoutes.exchangeProposals
            : AppRoutes.exchangeProposalPath(item.targetProposalId!),
      NotificationType.listingSaved ||
      NotificationType.wishlistForSale =>
        item.targetListingId == null
            ? AppRoutes.myStore
            : AppRoutes.listingDetailsPath(item.targetListingId!),
      NotificationType.reviewLiked ||
      NotificationType.bookCommented =>
        item.targetBookId == null
            ? null
            : AppRoutes.bookDetailsPath(item.targetBookId!),
      NotificationType.postLiked ||
      NotificationType.postCommented =>
        item.targetPostId == null
            ? AppRoutes.yourPosts
            : AppRoutes.postDetailsPath(item.targetPostId!),
      NotificationType.readingReminder => item.targetBookId == null
          ? AppRoutes.myLibrary
          : AppRoutes.readingCompanionPath(item.targetBookId!),
      NotificationType.sellerReviewed => AppRoutes.myStore,
      NotificationType.packageActivated => AppRoutes.packages,
    };

/// The page a push message opens. Its data has the alert's columns.
String pushTarget(Map<String, dynamic> data) {
  final item = NotificationModel.fromRow({'id': '', ...data});
  return (item == null ? null : notificationTarget(item)) ??
      AppRoutes.notifications;
}
