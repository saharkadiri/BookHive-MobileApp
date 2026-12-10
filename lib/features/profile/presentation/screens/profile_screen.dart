import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/bloc/sync_cubit.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/bookhive_artwork.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_chip.dart';
import '../../../../core/widgets/my_confirmation_dialog.dart';
import '../../../../core/widgets/my_progress_button.dart';
import '../../../../core/widgets/my_snack_bar.dart';
import '../../../../core/widgets/post_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../../community/logic/community_bloc.dart';
import '../../../community/presentation/widgets/comments_bottom_sheet.dart';
import '../../../community/presentation/widgets/post_action_helpers.dart';
import '../../../discovery/logic/book_catalog_bloc.dart';
import '../../../library/logic/library_bloc.dart';
import '../../../notifications/logic/notifications_bloc.dart';
import '../../../store/logic/store_bloc.dart';

/// Profile
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  String _formatPages(int pages) {
    if (pages >= 1000) {
      return '${(pages / 1000).toStringAsFixed(1)}k';
    }
    return '$pages';
  }

  Future<void> _openEditProfileDialog(BuildContext context) async {
    final user = context.read<AuthBloc>().state.user;
    if (user == null) return;
    final nameCtrl = TextEditingController(text: user.fullName);
    final bioCtrl = TextEditingController(text: user.bio);
    final phoneCtrl = TextEditingController(text: user.phone);

    final l10n = AppLocalizations.of(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.editProfile, style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 14),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Full name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: bioCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Bio'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              decoration: const InputDecoration(labelText: 'Phone number'),
            ),
            const SizedBox(height: 18),
            MyProgressButton(
              label: l10n.saveProfile,
              borderRadius: 12,
              onPressedAsync: () async {
                context.read<AuthBloc>().add(
                      AuthProfileUpdated(
                        user.copyWith(
                          fullName: nameCtrl.text.trim(),
                          bio: bioCtrl.text.trim(),
                          phone: phoneCtrl.text.trim(),
                        ),
                      ),
                    );
                Navigator.of(ctx).pop();
                MySnackBar.showSuccess(context, 'Profile updated.');
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final ok = await MyConfirmationDialog.show(
      context,
      title: l10n.disconnectTitle,
      message: l10n.disconnectMessage,
      confirmLabel: l10n.disconnect,
      cancelLabel: l10n.cancel,
    );
    if (ok && context.mounted) {
      context.read<AuthBloc>().add(const AuthLogoutRequested());
      context.go(AppRoutes.welcome);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = context.watch<AuthBloc>().state.user;
    final libState = context.watch<LibraryBloc>().state;
    final storeState = context.watch<StoreBloc>().state;
    final commState = context.watch<CommunityBloc>().state;
    final currentLocale = context.watch<LocaleCubit>().state;

    final myListings =
        user == null ? const [] : storeState.listingsForUser(user.id);
    final myPosts = user == null ? const [] : commState.postsByUser(user.id);

    return Scaffold(
      // Profile page
      appBar: const HiveAppBar(isProfilePage: true),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: HoneycombPatternPainter(
                    lineColor: context.borderColor.withAlpha(110),
                    hexRadius: 24,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: () => _openEditProfileDialog(context),
                      child: ReaderCircleAvatar(
                        initials: user?.initials ?? 'LN',
                        radius: 42,
                        showEditBadge: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      user?.fullName ?? 'Lina Noui',
                      style:
                          Theme.of(context).textTheme.headlineMedium?.copyWith(
                                fontFamily: 'Georgia',
                              ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '@${user?.username ?? 'linareads'}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '"${user?.bio ?? 'Finding magic between the pages.'}"',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontStyle: FontStyle.italic,
                            fontFamily: 'Georgia',
                          ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      alignment: WrapAlignment.center,
                      children: (user?.favoriteGenres ??
                              const [
                                'Literary Fiction',
                                'Fantasy',
                                'Historical'
                              ])
                          .asMap()
                          .entries
                          .map((entry) {
                        final isFirst = entry.key == 0;
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: isFirst
                                ? AppColors.honeySoft
                                : context.cardColor,
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: context.borderColor),
                          ),
                          child: Text(
                            entry.value,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isFirst
                                  ? AppColors.espresso
                                  : context.textPrimary,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    HiveButton(
                      label: l10n.editProfile,
                      leadingIcon: Icons.edit_outlined,
                      variant: HiveButtonVariant.secondary,
                      borderRadius: 14,
                      height: 46,
                      onPressed: () => _openEditProfileDialog(context),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Stats card
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: HiveStatsCard(
              items: [
                ('${libState.finished.length}', l10n.booksRead, null),
                (_formatPages(libState.totalPagesRead), l10n.pagesLabel, null),
                (
                  libState.averagePersonalRating.toStringAsFixed(1),
                  l10n.avgRating,
                  null
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: _QuickNavTile(
                    title: l10n.myGoals,
                    metric:
                        '${libState.finished.length} / ${user?.yearlyGoalTarget ?? 24}',
                    subtitle: 'books this year',
                    footer: '1 / 3 this month',
                    onTap: () {
                      MySnackBar.showInfo(
                        context,
                        'Detailed Reading Goals screen is scheduled post-MVP.',
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickNavTile(
                    title: l10n.myLibraryTitle,
                    metric: '${libState.finished.length}',
                    subtitle: 'finished books',
                    footer:
                        '${libState.reading.length} reading · ${libState.wantToRead.length} saved',
                    onTap: () => context.push(AppRoutes.myLibrary),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickNavTile(
                    title: l10n.myShop,
                    metric: '${myListings.length}',
                    subtitle: 'active listings',
                    footer:
                        '${user?.sellerRating ?? 4.9} ★ · ${user?.sellerReviewCount ?? 28} rev',
                    onTap: () => context.push(AppRoutes.myStore),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Language & RTL selector
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: HiveCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.languageLabel,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      HiveChip(
                        label: l10n.languageEnglish,
                        isSelected: currentLocale.languageCode == 'en',
                        onTap: () => context
                            .read<LocaleCubit>()
                            .setLocale(const Locale('en')),
                      ),
                      HiveChip(
                        label: l10n.languageFrench,
                        isSelected: currentLocale.languageCode == 'fr',
                        onTap: () => context
                            .read<LocaleCubit>()
                            .setLocale(const Locale('fr')),
                      ),
                      HiveChip(
                        label: l10n.languageArabic,
                        isSelected: currentLocale.languageCode == 'ar',
                        onTap: () => context
                            .read<LocaleCubit>()
                            .setLocale(const Locale('ar')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Sprint 1 Server Sync & Push Notification Demo Controls
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: BlocConsumer<SyncCubit, SyncState>(
              listenWhen: (p, c) =>
                  c.lastResult != null && p.lastResult != c.lastResult,
              listener: (context, syncState) {
                if (syncState.lastResult != null) {
                  MySnackBar.showFromResult(context, syncState.lastResult!);
                  if (syncState.lastResult!.success) {
                    context
                        .read<BookCatalogBloc>()
                        .add(const BooksLoadRequested());
                    context
                        .read<LibraryBloc>()
                        .add(const LibraryLoadRequested());
                    context.read<StoreBloc>().add(const StoreLoadRequested());
                    context
                        .read<CommunityBloc>()
                        .add(const CommunityLoadRequested());
                    context
                        .read<NotificationsBloc>()
                        .add(const NotificationsLoadRequested());
                  }
                }
              },
              builder: (context, syncState) {
                return HiveCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.syncAndPushTitle,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: syncState.isOnline
                                  ? Colors.green.withAlpha(30)
                                  : AppColors.honeySoft,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              syncState.isOnline ? 'Online' : 'Offline-first',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: syncState.isOnline
                                    ? Colors.green.shade800
                                    : AppColors.espresso,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      MyProgressButton(
                        label: l10n.syncNow,
                        leadingIcon: Icons.sync_rounded,
                        variant: HiveButtonVariant.outlined,
                        height: 44,
                        borderRadius: 12,
                        isLoading: syncState.status.isLoading,
                        onPressed: () =>
                            context.read<SyncCubit>().syncNow(),
                      ),
                      const SizedBox(height: 8),
                      BlocBuilder<NotificationsBloc, NotificationsState>(
                        builder: (context, notifState) => MyProgressButton(
                          label: l10n.testPush,
                          leadingIcon: Icons.notifications_active_outlined,
                          variant: HiveButtonVariant.primary,
                          height: 44,
                          borderRadius: 12,
                          isLoading: notifState.status.isLoading,
                          onPressed: () {
                            context.read<NotificationsBloc>().add(
                                  NotificationTestPushRequested(
                                    userId: user?.id ?? 'u_lina',
                                  ),
                                );
                            MySnackBar.showInfo(
                              context,
                              'Sending push notification...',
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),

          // User's Posts section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: HiveSectionHeader(
              title: l10n.postsLabel,
              actionLabel: l10n.seeAll,
              onActionTap: () => context.push(AppRoutes.yourPosts),
            ),
          ),
          const SizedBox(height: 10),
          if (myPosts.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: HiveCard(
                child: Text(
                  'Your community posts will appear here once you share with the hive.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            )
          else
            ...myPosts.take(2).map(
                  (post) => Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: PostCard(
                      post: post,
                      isOwnPost: true,
                      onLikeTap: () => context
                          .read<CommunityBloc>()
                          .add(CommunityPostLikeToggled(post.id)),
                      onCommentTap: () =>
                          showPostCommentsSheet(context, post.id),
                      onBookTagTap: post.taggedBookId == null
                          ? null
                          : () => context.push(
                                AppRoutes.bookDetailsPath(post.taggedBookId!),
                              ),
                      onMenuSelected: (action) => handlePostMenuAction(
                        context,
                        post: post,
                        action: action,
                      ),
                    ),
                  ),
                ),

          // Disconnect btn
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: HiveButton(
              label: l10n.disconnect,
              leadingIcon: Icons.logout_rounded,
              variant: HiveButtonVariant.outlined,
              borderRadius: 14,
              height: 46,
              onPressed: () => _confirmLogout(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickNavTile extends StatelessWidget {
  final String title;
  final String metric;
  final String subtitle;
  final String footer;
  final VoidCallback onTap;

  const _QuickNavTile({
    required this.title,
    required this.metric,
    required this.subtitle,
    required this.footer,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return HiveCard(
      onTap: onTap,
      padding: const EdgeInsets.all(11),
      borderRadius: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  size: 14, color: context.textSecondary),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            metric,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
          ),
          const SizedBox(height: 6),
          Text(
            footer,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10),
          ),
        ],
      ),
    );
  }
}
