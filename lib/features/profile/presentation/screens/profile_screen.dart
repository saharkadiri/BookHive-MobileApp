import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/services/fcm_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_cubit.dart';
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
import '../../../library/logic/library_bloc.dart';
import '../../../store/logic/store_bloc.dart';
import '../../logic/goals_cubit.dart';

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
              decoration: InputDecoration(labelText: l10n.fullNameLabel),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: bioCtrl,
              maxLines: 2,
              decoration: InputDecoration(labelText: l10n.bioLabel),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              decoration: InputDecoration(labelText: l10n.phoneNumberLabel),
            ),
            const SizedBox(height: 18),
            MyProgressButton(
              label: l10n.saveProfile,
              borderRadius: 12,
              onPressedAsync: () async {
                final authBloc = context.read<AuthBloc>();
                final previousResult = authBloc.state.lastResult;
                authBloc.add(
                  AuthProfileUpdated(
                    user.copyWith(
                      fullName: nameCtrl.text.trim(),
                      bio: bioCtrl.text.trim(),
                      phone: phoneCtrl.text.trim(),
                    ),
                  ),
                );
                final savedState = await authBloc.stream.firstWhere(
                  (state) =>
                      !state.status.isLoading &&
                      !identical(state.lastResult, previousResult),
                );
                if (!ctx.mounted || !context.mounted) return;
                if (savedState.lastResult?.success == true) {
                  Navigator.of(ctx).pop();
                  MySnackBar.showSuccess(context, l10n.profileUpdated);
                } else {
                  MySnackBar.showError(
                    context,
                    savedState.lastResult?.message ?? l10n.profileUpdateFailed,
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickProfileImage(BuildContext context) async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        imageQuality: 85,
      );
      if (image == null || !context.mounted) return;

      var extension = image.name.split('.').last.toLowerCase();
      if (extension != 'jpg' &&
          extension != 'jpeg' &&
          extension != 'png' &&
          extension != 'webp') {
        extension = switch (image.mimeType?.toLowerCase()) {
          'image/jpeg' || 'image/jpg' => 'jpg',
          'image/png' => 'png',
          'image/webp' => 'webp',
          _ => extension,
        };
      }
      final contentType = switch (extension) {
        'jpg' || 'jpeg' => 'image/jpeg',
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => null,
      };
      if (contentType == null) {
        MySnackBar.showError(
          context,
          AppLocalizations.of(context).chooseImageFormat,
        );
        return;
      }

      final authBloc = context.read<AuthBloc>();
      final previousResult = authBloc.state.lastResult;
      authBloc.add(
        AuthAvatarUploadRequested(
          bytes: await image.readAsBytes(),
          extension: extension == 'jpeg' ? 'jpg' : extension,
          contentType: contentType,
        ),
      );
      final savedState = await authBloc.stream.firstWhere(
        (state) =>
            !state.status.isLoading &&
            !identical(state.lastResult, previousResult),
      );
      if (!context.mounted) return;
      if (savedState.lastResult?.success == true &&
          (savedState.user?.avatarUrl?.isNotEmpty ?? false)) {
        MySnackBar.showSuccess(
            context, AppLocalizations.of(context).profileImageUploaded);
      } else {
        MySnackBar.showError(
          context,
          savedState.lastResult?.message ??
              AppLocalizations.of(context).profileImageUploadFailed,
        );
      }
    } on Exception catch (error) {
      if (context.mounted) MySnackBar.showError(context, error.toString());
    }
  }

  Future<void> _openSettingsSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: BlocBuilder<ThemeCubit, ThemeMode>(
            builder: (ctx, themeMode) {
              return BlocBuilder<LocaleCubit, Locale>(
                builder: (ctx, currentLocale) {
                  final l10n = AppLocalizations.of(ctx);
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.settingsTitle,
                        style: Theme.of(ctx).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        secondary: Icon(
                          ctx.isDark
                              ? Icons.wb_sunny_rounded
                              : Icons.dark_mode_rounded,
                          color: AppColors.honeyDark,
                        ),
                        title: Text(
                          l10n.darkAppearance,
                          style: Theme.of(ctx).textTheme.titleSmall,
                        ),
                        subtitle: Text(
                          themeMode == ThemeMode.dark
                              ? l10n.darkMode
                              : l10n.lightMode,
                          style: Theme.of(ctx).textTheme.bodySmall,
                        ),
                        activeThumbColor: AppColors.honey,
                        value: ctx.isDark,
                        onChanged: (_) => ctx.read<ThemeCubit>().toggleTheme(),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.notifications_active_outlined,
                            color: AppColors.honeyDark),
                        title: Text(l10n.testNotification,
                            style: Theme.of(ctx).textTheme.titleSmall),
                        subtitle: Text(l10n.testNotificationHelp,
                            style: Theme.of(ctx).textTheme.bodySmall),
                        trailing: IconButton(
                          tooltip: l10n.testNotification,
                          icon: const Icon(Icons.send_rounded),
                          onPressed: () async {
                            try {
                              await FcmService.showTestNotification(
                                title: l10n.testNotificationTitle,
                                body: l10n.testNotificationBody,
                              );
                            } catch (_) {
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(
                                      content:
                                          Text(l10n.notificationTestFailed)),
                                );
                              }
                            }
                          },
                        ),
                      ),
                      const Divider(height: 20),
                      Text(
                        l10n.languageLabel,
                        style: Theme.of(ctx).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          HiveChip(
                            label: l10n.languageEnglish,
                            isSelected: currentLocale.languageCode == 'en',
                            onTap: () => ctx
                                .read<LocaleCubit>()
                                .setLocale(const Locale('en')),
                          ),
                          HiveChip(
                            label: l10n.languageFrench,
                            isSelected: currentLocale.languageCode == 'fr',
                            onTap: () => ctx
                                .read<LocaleCubit>()
                                .setLocale(const Locale('fr')),
                          ),
                          HiveChip(
                            label: l10n.languageArabic,
                            isSelected: currentLocale.languageCode == 'ar',
                            onTap: () => ctx
                                .read<LocaleCubit>()
                                .setLocale(const Locale('ar')),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              );
            },
          ),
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

    final myListings =
        user == null ? const [] : storeState.listingsForUser(user.id);
    final myPosts = user == null ? const [] : commState.postsByUser(user.id);

    return Scaffold(
      // Profile page
      appBar: HiveAppBar(
        isProfilePage: true,
        onSettingsTap: () => _openSettingsSheet(context),
      ),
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
                      onTap: () => _pickProfileImage(context),
                      child: ReaderCircleAvatar(
                        initials: user?.initials ?? 'BH',
                        radius: 42,
                        showEditBadge: true,
                        badgeIcon: Icons.add_a_photo_outlined,
                        imageUrl: user?.avatarUrl,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      user?.fullName ?? '',
                      style:
                          Theme.of(context).textTheme.headlineMedium?.copyWith(
                                fontFamily: 'Georgia',
                              ),
                    ),
                    const SizedBox(height: 2),
                    const SizedBox(height: 6),
                    if (user?.bio.isNotEmpty == true)
                      Text(
                        user!.bio,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontStyle: FontStyle.italic,
                              fontFamily: 'Georgia',
                            ),
                      ),
                    if (user?.favoriteGenres.isNotEmpty == true) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        children:
                            user!.favoriteGenres.asMap().entries.map((entry) {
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
                              switch (entry.value) {
                                'Fiction' => l10n.categoryFiction,
                                'Romance' => l10n.categoryRomance,
                                'Mystery' => l10n.categoryMystery,
                                'Fantasy' => l10n.categoryFantasy,
                                'Nonfiction' => l10n.categoryNonfiction,
                                'Contemporary' => l10n.categoryContemporary,
                                'Historical' => l10n.categoryHistorical,
                                'Satire' => l10n.categorySatire,
                                _ => entry.value,
                              },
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
                    ],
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
                  child: Builder(
                    builder: (context) {
                      final goalTarget = context.select(
                        (GoalsCubit g) => g.state.yearlyTarget,
                      );
                      final effectiveTarget = goalTarget > 0
                          ? goalTarget
                          : (user?.yearlyGoalTarget ?? 0);
                      return _QuickNavTile(
                        title: l10n.myGoals,
                        metric: effectiveTarget > 0
                            ? '${libState.finished.length} / $effectiveTarget'
                            : '${libState.finished.length}',
                        subtitle: l10n.booksFinished,
                        footer:
                            '${libState.reading.length} ${l10n.currentlyReadingCount}',
                        onTap: () => context.push(AppRoutes.myGoals),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickNavTile(
                    title: l10n.myLibraryTitle,
                    metric: '${libState.finished.length}',
                    subtitle: l10n.finishedBooks,
                    footer: l10n
                        .readingAndSaved(libState.wantToRead.length.toString()),
                    onTap: () => context.push(AppRoutes.myLibrary),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickNavTile(
                    title: l10n.myShop,
                    metric: '${myListings.length}',
                    subtitle: l10n.activeListings,
                    footer: (user?.sellerReviewCount ?? 0) > 0
                        ? '${user!.sellerRating} ★ · ${user.sellerReviewCount} rev'
                        : l10n.noSellerReviews,
                    onTap: () => context.push(AppRoutes.myStore),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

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
                  l10n.communityPostsEmpty,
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
            style:
                Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
          ),
          const SizedBox(height: 6),
          Text(
            footer,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style:
                Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10),
          ),
        ],
      ),
    );
  }
}
