import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_empty_state.dart';
import '../../../../core/widgets/post_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../logic/community_bloc.dart';
import '../widgets/add_post_bottom_sheet.dart';
import '../widgets/comments_bottom_sheet.dart';
import '../widgets/post_action_helpers.dart';

///  Community Feed
class CommunityFeedScreen extends StatelessWidget {
  const CommunityFeedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = context.watch<AuthBloc>().state.user;

    return Scaffold(
      appBar: const HiveAppBar(),
      floatingActionButton: FloatingActionButton(
        heroTag: 'community_add_post_fab',
        backgroundColor: AppColors.honey,
        foregroundColor: AppColors.espresso,
        elevation: 3,
        onPressed: () => showAddPostBottomSheet(context),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      body: BlocBuilder<CommunityBloc, CommunityState>(
        builder: (context, state) {
          final posts = state.visiblePosts;

          if (state.status.isLoading && state.posts.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.status.isFailure && state.posts.isEmpty) {
            return HiveEmptyState(
              title: 'The hive could not load',
              subtitle: state.errorMessage ?? 'Please try again.',
              primaryLabel: 'Retry',
              onPrimaryTap: () => context
                  .read<CommunityBloc>()
                  .add(const CommunityLoadRequested()),
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 92),
            children: [
              Text(
                l10n.communityTitle,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 2),
              Text(
                l10n.communitySubtitle,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),

              // Compose bar
              HiveCard(
                onTap: () => showAddPostBottomSheet(context),
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    HexAvatar(initials: user?.initials ?? 'BH', size: 38),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: context.surfaceAltColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          l10n.shareWithHiveHint,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Feed posts
              if (posts.isEmpty)
                const HiveEmptyState(
                  title: 'No posts yet',
                  subtitle: 'Be the first to share something with the hive.',
                )
              else
                ...posts.map(
                  (post) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: PostCard(
                      post: post,
                      isOwnPost: post.authorId == user?.id,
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
            ],
          );
        },
      ),
    );
  }
}
