import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/models/notification_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/my_snack_bar.dart';
import '../../../../core/localization/relative_time_localization.dart';
import '../../../../l10n/app_localizations.dart';
import '../../logic/notifications_bloc.dart';

///Notifications
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context
            .read<NotificationsBloc>()
            .add(const NotificationsLoadRequested());
      }
    });
  }

  void _handleNotificationTap(BuildContext context, NotificationModel item) {
    context.read<NotificationsBloc>().add(NotificationMarkedRead(item.id));

    switch (item.type) {
      case NotificationType.exchangeAccepted:
        if (item.contactPhone != null) {
          Clipboard.setData(ClipboardData(text: item.contactPhone!));
          MySnackBar.showSuccess(
            context,
            'Copied ${item.actorName} phone: ${item.contactPhone}',
          );
        }
        break;
      case NotificationType.exchangeProposal:
        _showProposalPreviewSheet(context, item);
        break;
      case NotificationType.listingSaved:
        if (item.targetListingId != null) {
          context.push(AppRoutes.listingDetailsPath(item.targetListingId!));
        } else {
          context.push(AppRoutes.myStore);
        }
        break;
      case NotificationType.reviewLiked:
        if (item.targetBookId != null) {
          context.push(AppRoutes.bookDetailsPath(item.targetBookId!));
        }
        break;
      case NotificationType.postLiked:
        context.push(AppRoutes.yourPosts);
        break;
    }
  }

  void _showProposalPreviewSheet(
    BuildContext context,
    NotificationModel item,
  ) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  HexAvatar(initials: item.actorInitials, size: 42),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Exchange proposal',
                            style: Theme.of(ctx).textTheme.titleLarge),
                        Text(
                          'From ${item.actorName}',
                          style: Theme.of(ctx).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              HiveCard(
                color: ctx.surfaceAltColor,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Book-for-book · No payment needed',
                      style: Theme.of(ctx).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${item.primaryBold ?? 'Offered book'}  ⇄  ${item.secondaryBold ?? 'Your book'}',
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    if (item.proposalNote != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        '"${item.proposalNote!}"',
                        style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                              fontStyle: FontStyle.italic,
                            ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: HiveButton(
                      label: 'Decline',
                      variant: HiveButtonVariant.outlined,
                      height: 46,
                      borderRadius: 12,
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        MySnackBar.showInfo(
                          context,
                          'This feature is left for Sprint 2.',
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: HiveButton(
                      label: 'Accept swap',
                      height: 46,
                      borderRadius: 12,
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        MySnackBar.showInfo(
                          context,
                          'This feature is left for Sprint 2.',
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: const HiveAppBar(
        showBack: true,
        isNotificationsPage: true,
      ),
      body: BlocConsumer<NotificationsBloc, NotificationsState>(
        listenWhen: (prev, curr) =>
            curr.lastResult != null && prev.lastResult != curr.lastResult,
        listener: (context, state) {
          if (state.lastResult != null) {
            MySnackBar.showFromResult(context, state.lastResult!);
          }
        },
        builder: (context, state) {
          final today = state.byGroup('TODAY');
          final yesterday = state.byGroup('YESTERDAY');
          final earlier = state.items
              .where((item) =>
                  item.groupLabel != 'TODAY' && item.groupLabel != 'YESTERDAY')
              .toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.notificationsTitle,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.whatsBuzzing,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (state.unreadCount > 0)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: () => context
                        .read<NotificationsBloc>()
                        .add(const NotificationsAllMarkedRead()),
                    child: Text(
                      l10n.markAllRead,
                      style: const TextStyle(
                        color: AppColors.honeyDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              if (state.items.isEmpty)
                HiveCard(
                  child: Row(
                    children: [
                      Icon(
                        Icons.notifications_none_rounded,
                        color: context.textSecondary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.noNotifications,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                if (today.isNotEmpty) ...[
                  Text(
                    l10n.todayLabel,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  const SizedBox(height: 10),
                  ...today.map(
                    (n) => _NotificationTile(
                      item: n,
                      onTap: () => _handleNotificationTap(context, n),
                      onRemoveTap: () => context
                          .read<NotificationsBloc>()
                          .add(NotificationRemoved(n.id)),
                      removeLabel: l10n.removeNotification,
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
                if (yesterday.isNotEmpty) ...[
                  Text(
                    l10n.yesterdayLabel,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  const SizedBox(height: 10),
                  ...yesterday.map(
                    (n) => _NotificationTile(
                      item: n,
                      onTap: () => _handleNotificationTap(context, n),
                      onRemoveTap: () => context
                          .read<NotificationsBloc>()
                          .add(NotificationRemoved(n.id)),
                      removeLabel: l10n.removeNotification,
                    ),
                  ),
                ],
                if (earlier.isNotEmpty) ...[
                  Text(
                    l10n.earlierLabel,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  const SizedBox(height: 10),
                  ...earlier.map(
                    (n) => _NotificationTile(
                      item: n,
                      onTap: () => _handleNotificationTap(context, n),
                      onRemoveTap: () => context
                          .read<NotificationsBloc>()
                          .add(NotificationRemoved(n.id)),
                      removeLabel: l10n.removeNotification,
                    ),
                  ),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final NotificationModel item;
  final VoidCallback onTap;
  final VoidCallback onRemoveTap;
  final String removeLabel;

  const _NotificationTile({
    required this.item,
    required this.onTap,
    required this.onRemoveTap,
    required this.removeLabel,
  });

  @override
  Widget build(BuildContext context) {
    final baseStyle = Theme.of(context).textTheme.bodyMedium;
    final boldStyle = baseStyle?.copyWith(fontWeight: FontWeight.w800);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: item.isRead
                ? Colors.transparent
                : context.surfaceAltColor.withAlpha(140),
            borderRadius: BorderRadius.circular(14),
            border: item.isRead
                ? null
                : Border.all(color: AppColors.honey.withAlpha(110)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  HexAvatar(initials: item.actorInitials, size: 42),
                  if (!item.isRead)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: AppColors.honey,
                          shape: BoxShape.circle,
                          border:
                              Border.all(color: context.bgColor, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: TextSpan(
                        style: baseStyle,
                        children: [
                          TextSpan(
                            text: item.type == NotificationType.postLiked
                                ? '${item.actorName} '
                                : item.actorName,
                            style: item.actorName.startsWith('Your')
                                ? baseStyle
                                : boldStyle,
                          ),
                          TextSpan(
                            text: item.type == NotificationType.postLiked
                                ? AppLocalizations.of(context).likedYourPost
                                : item.bodyPrefix,
                          ),
                          if (item.primaryBold != null)
                            TextSpan(text: item.primaryBold, style: boldStyle),
                          if (item.middleText != null)
                            TextSpan(text: item.middleText),
                          if (item.secondaryBold != null)
                            TextSpan(
                                text: item.secondaryBold, style: boldStyle),
                          if (item.bodySuffix != null)
                            TextSpan(text: item.bodySuffix),
                        ],
                      ),
                    ),
                    if (item.categoryTag != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        item.categoryTag!,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                    if (item.actionLabel != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        item.actionLabel!,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: item.type == NotificationType.exchangeProposal
                              ? AppColors.honeyDark
                              : context.textPrimary,
                        ),
                      ),
                    ],
                    if (item.timeAgo != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        localizedRelativeTime(
                          AppLocalizations.of(context),
                          item.timeAgo!,
                        ),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              if (item.isRead)
                IconButton(
                  tooltip: removeLabel,
                  visualDensity: VisualDensity.compact,
                  onPressed: onRemoveTap,
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
