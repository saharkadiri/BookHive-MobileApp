import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/localization/date_localization.dart';
import '../../../../core/models/notification_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_empty_state.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../logic/notification_target.dart';
import '../../logic/notifications_bloc.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<NotificationsBloc>().add(const NotificationsLoadRequested());
  }

  void _open(NotificationModel item) {
    if (!item.isRead) {
      context.read<NotificationsBloc>().add(NotificationMarkedRead(item.id));
    }
    final target = notificationTarget(item);
    if (target != null) context.push(target);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final state = context.watch<NotificationsBloc>().state;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final groups = <String, List<NotificationModel>>{};
    for (final item in state.items) {
      final label = !item.createdAt.isBefore(today)
          ? l10n.todayLabel
          : !item.createdAt.isBefore(yesterday)
              ? l10n.yesterdayLabel
              : l10n.earlierLabel;
      groups.putIfAbsent(label, () => []).add(item);
    }

    return Scaffold(
      appBar: const HiveAppBar(showBack: true, isNotificationsPage: true),
      body: BlocListener<NotificationsBloc, NotificationsState>(
        listenWhen: (previous, current) =>
            current.status.isFailure && !previous.status.isFailure,
        listener: (context, state) =>
            MySnackBar.showError(context, state.errorMessage ?? ''),
        child: RefreshIndicator(
          onRefresh: () async {
            final bloc = context.read<NotificationsBloc>()
              ..add(const NotificationsLoadRequested(withReminders: true));
            await bloc.stream.firstWhere((state) => !state.status.isLoading);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              Text(l10n.notificationsTitle, style: text.headlineMedium),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(l10n.whatsBuzzing, style: text.bodySmall),
                  ),
                  if (state.unreadCount > 0)
                    TextButton(
                      onPressed: () => context
                          .read<NotificationsBloc>()
                          .add(const NotificationsAllMarkedRead()),
                      child: Text(l10n.markAllRead),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (state.items.isEmpty)
                state.status.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : HiveEmptyState(
                        isHappy: true,
                        title: l10n.noNotifications,
                        subtitle: l10n.noNotificationsHelp,
                      ),
              for (final MapEntry(key: label, value: items)
                  in groups.entries) ...[
                Text(label, style: text.labelSmall),
                const SizedBox(height: 10),
                for (final item in items)
                  _NotificationTile(
                    key: ValueKey(item.id),
                    item: item,
                    onTap: () => _open(item),
                  ),
                const SizedBox(height: 14),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

String _localDate(AppLocalizations l10n, String isoDate) {
  final date = DateTime.tryParse(isoDate);
  return date == null
      ? isoDate
      : DateFormat.yMMMd(l10n.localeName).format(date);
}

/// The sentence of an alert, in the reader's language. Bold parts are between
/// asterisks in the translations.
String notificationSentence(AppLocalizations l10n, NotificationModel item) {
  final name = item.actorName;
  final first = item.primaryBold ?? '';
  final second = item.secondaryBold ?? '';
  return switch (item.type) {
    NotificationType.exchangeAccepted =>
      l10n.alertExchangeAccepted(name, first, second),
    NotificationType.exchangeProposal =>
      l10n.alertExchangeProposal(name, first, second),
    NotificationType.exchangeDeclined =>
      l10n.alertExchangeDeclined(name, first, second),
    NotificationType.listingSaved =>
      l10n.alertListingSaved(int.tryParse(second) ?? 1, first),
    NotificationType.reviewLiked => l10n.alertReviewLiked(name, first),
    NotificationType.postLiked => l10n.alertPostLiked(name),
    NotificationType.postCommented => l10n.alertPostCommented(name),
    NotificationType.bookCommented => l10n.alertBookCommented(name, first),
    NotificationType.wishlistForSale => l10n.alertWishlist(name, first),
    NotificationType.readingReminder => second.isEmpty
        ? l10n.alertReminder(first)
        : l10n.alertDeadline(first, _localDate(l10n, second)),
    NotificationType.sellerReviewed => l10n.alertSellerReviewed(name),
    NotificationType.packageActivated => l10n.alertPackageActive,
  };
}

IconData _iconOf(NotificationType type) => switch (type) {
      NotificationType.exchangeAccepted ||
      NotificationType.exchangeProposal ||
      NotificationType.exchangeDeclined =>
        Icons.swap_horiz_rounded,
      NotificationType.reviewLiked ||
      NotificationType.postLiked =>
        Icons.favorite_rounded,
      NotificationType.postCommented ||
      NotificationType.bookCommented =>
        Icons.chat_bubble_rounded,
      NotificationType.listingSaved ||
      NotificationType.wishlistForSale =>
        Icons.storefront_rounded,
      NotificationType.readingReminder => Icons.auto_stories_rounded,
      NotificationType.sellerReviewed => Icons.star_rounded,
      NotificationType.packageActivated => Icons.workspace_premium_rounded,
    };

class _NotificationTile extends StatelessWidget {
  final NotificationModel item;
  final VoidCallback onTap;
  const _NotificationTile({super.key, required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final phone = item.contactPhone ?? '';
    // A title may itself hold an asterisk, so split on the translated markers.
    final parts = notificationSentence(l10n, item).split('*');

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: item.isRead ? context.cardColor : context.surfaceAltColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: context.borderColor),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 4, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    HexAvatar(
                      initials: item.actorName.isEmpty
                          ? 'HB'
                          : initialsOf(item.actorName),
                      size: 42,
                    ),
                    PositionedDirectional(
                      end: -5,
                      bottom: -3,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.honey,
                          shape: BoxShape.circle,
                          border: Border.all(color: context.cardColor),
                        ),
                        child: Icon(
                          _iconOf(item.type),
                          size: 12,
                          color: AppColors.espresso,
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
                      Text.rich(
                        TextSpan(
                          style: text.bodyMedium,
                          children: [
                            for (final (index, part) in parts.indexed)
                              TextSpan(
                                text: part,
                                style: index.isOdd
                                    ? const TextStyle(
                                        fontWeight: FontWeight.w700)
                                    : null,
                              ),
                          ],
                        ),
                      ),
                      if (phone.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(l10n.contactEyebrow, style: text.labelSmall),
                        TextButton.icon(
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: phone));
                            if (context.mounted) {
                              MySnackBar.showSuccess(context,
                                  l10n.phoneCopied(leftToRight(phone)));
                            }
                          },
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          label: Text(l10n.contactThemAt(leftToRight(phone))),
                        ),
                      ],
                      if (item.type == NotificationType.exchangeProposal) ...[
                        const SizedBox(height: 6),
                        Text(
                          l10n.viewProposal,
                          style: text.titleSmall
                              ?.copyWith(color: context.accentText),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        relativeDate(context, item.createdAt),
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (!item.isRead)
                  Semantics(
                    label: l10n.unreadLabel,
                    child: Container(
                      width: 9,
                      height: 9,
                      margin: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(
                        color: AppColors.honey,
                        shape: BoxShape.circle,
                      ),
                    ),
                  )
                else
                  IconButton(
                    tooltip: l10n.removeNotification,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.close_rounded,
                        size: 18, color: context.textSecondary),
                    onPressed: () => context
                        .read<NotificationsBloc>()
                        .add(NotificationRemoved(item.id)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
