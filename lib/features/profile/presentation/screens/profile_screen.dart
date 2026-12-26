import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/localization/genre_localization.dart';
import '../../../../core/models/listing_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/bloc_result.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/paper.dart';
import '../../../../core/widgets/photo_picker.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../../community/logic/community_bloc.dart';
import '../../../community/presentation/widgets/post_list_item.dart';
import '../../../library/logic/library_bloc.dart';
import '../../../store/logic/store_bloc.dart';
import '../../logic/goals_cubit.dart';
import '../widgets/edit_profile_sheet.dart';
import '../widgets/settings_sheet.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  String _formatPages(int pages) {
    if (pages >= 1000) {
      return '${(pages / 1000).toStringAsFixed(1)}k';
    }
    return '$pages';
  }

  Future<void> _pickProfileImage(BuildContext context) async {
    final photo = await pickPhotoOrExplain(context, maxWidth: 1024);
    if (photo == null || !context.mounted) return;
    final l10n = AppLocalizations.of(context);
    final result = await addAndWait(
      context.read<AuthBloc>(),
      AuthAvatarUploadRequested(photo),
      resultOf: (state) => state.status.isLoading ? null : state.lastResult,
    );
    if (!context.mounted) return;
    if (result.success) {
      MySnackBar.showSuccess(context, l10n.profileImageUploaded);
    } else {
      MySnackBar.showError(context, l10n.profileImageUploadFailed);
    }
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
      // The app goes to the welcome page once the session has ended.
      context.read<AuthBloc>().add(const AuthLogoutRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = context.watch<AuthBloc>().state.user;
    final libState = context.watch<LibraryBloc>().state;
    final storeState = context.watch<StoreBloc>().state;
    final commState = context.watch<CommunityBloc>().state;

    final myListings = user == null
        ? const <StoreListingModel>[]
        : storeState
            .listingsForUser(user.id)
            .where((l) => l.status == ListingStatus.available)
            .toList();
    final goals = context.watch<GoalsCubit>().state;
    final now = DateTime.now();
    final myPosts = user == null ? const [] : commState.postsByUser(user.id);

    return Scaffold(
      appBar: HiveAppBar(
        isProfilePage: true,
        onSettingsTap: () => showSettingsSheet(context),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            child: Column(
              children: [
                ReaderCard(
                  code: user?.id ?? '',
                  avatar: GestureDetector(
                    onTap: () => _pickProfileImage(context),
                    child: ReaderCircleAvatar(
                      initials: user?.initials ?? 'BH',
                      radius: 38,
                      showEditBadge: true,
                      badgeIcon: Icons.add_a_photo_outlined,
                      imageUrl: user?.avatarUrl,
                    ),
                  ),
                  name: user?.fullName ?? '',
                  facts: [
                    if (user?.username.isNotEmpty == true)
                      leftToRight('@${user!.username}'),
                    if (user?.city.isNotEmpty == true) user!.city,
                  ],
                  bio: user?.bio ?? '',
                  genres: [
                    for (final genre
                        in user?.favoriteGenres ?? const <String>[])
                      localizedGenre(l10n, genre),
                  ],
                ),
                const SizedBox(height: 14),
                HiveButton(
                  label: l10n.editProfile,
                  leadingIcon: Icons.edit_outlined,
                  variant: HiveButtonVariant.secondary,
                  borderRadius: 14,
                  height: 46,
                  onPressed: user == null
                      ? null
                      : () => showEditProfileSheet(context, user),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: HiveStatsCard(
              items: [
                ('${libState.finished.length}', l10n.booksRead, null),
                (_formatPages(libState.totalPagesRead), l10n.pagesLabel, null),
                (
                  libState.averagePersonalRating?.toStringAsFixed(1) ?? '–',
                  l10n.avgRating,
                  null
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _QuickNavTile(
                      icon: Icons.flag_rounded,
                      title: l10n.myGoals,
                      metric: goals.yearlyTarget > 0
                          ? '${libState.finishedIn(now.year)} / ${goals.yearlyTarget}'
                          : '${libState.finishedIn(now.year)}',
                      subtitle: l10n.booksThisYear,
                      footer: goals.monthlyTarget > 0
                          ? l10n.goalMonthProgress(
                              libState.finishedIn(now.year, now.month),
                              goals.monthlyTarget,
                            )
                          : '${libState.activeReading.length} ${l10n.currentlyReadingCount}',
                      onTap: () => context.push(AppRoutes.myGoals),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _QuickNavTile(
                      icon: Icons.auto_stories_rounded,
                      title: l10n.myLibraryTitle,
                      metric: '${libState.finished.length}',
                      subtitle: l10n.finishedBooks,
                      footer: l10n.libraryCounts(
                        libState.reading.length,
                        libState.wantToRead.length,
                      ),
                      onTap: () => context.push(AppRoutes.myLibrary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _QuickNavTile(
                      icon: Icons.storefront_rounded,
                      title: l10n.myShop,
                      metric: '${myListings.length}',
                      subtitle: l10n.activeListings,
                      footer: (user?.sellerReviewCount ?? 0) > 0
                          ? '${user!.sellerRating} ★ · ${l10n.storeReviewsCount(user.sellerReviewCount)}'
                          : l10n.noSellerReviews,
                      onTap: () => context.push(AppRoutes.myStore),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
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
                  l10n.communityPostsEmpty,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            )
          else
            for (final post in myPosts.take(2))
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: PostListItem(key: ValueKey(post.id), post: post),
              ),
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
  final IconData icon;
  final String title;
  final String metric;
  final String subtitle;
  final String footer;
  final VoidCallback onTap;

  const _QuickNavTile({
    required this.icon,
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
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: context.woodColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: AppColors.honeySoft),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          Text(
            metric,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style:
                Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
          ),
          const SizedBox(height: 6),
          Text(
            footer,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style:
                Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }
}
