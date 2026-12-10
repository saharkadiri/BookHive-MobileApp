import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_empty_state.dart';
import '../../../../core/widgets/post_card.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../../community/logic/community_bloc.dart';
import '../../../community/presentation/widgets/add_post_bottom_sheet.dart';
import '../../../community/presentation/widgets/comments_bottom_sheet.dart';
import '../../../community/presentation/widgets/post_action_helpers.dart';

/// Your posts
class YourPostsScreen extends StatelessWidget {
  const YourPostsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthBloc>().state.user;
    final posts = context.select(
      (CommunityBloc b) =>
          user == null ? const [] : b.state.postsByUser(user.id),
    );

    return Scaffold(
      appBar: const HiveAppBar(showBack: true, title: 'Your posts'),
      floatingActionButton: FloatingActionButton(
        heroTag: 'your_posts_fab',
        backgroundColor: AppColors.honey,
        foregroundColor: AppColors.espresso,
        onPressed: () => showAddPostBottomSheet(context),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 92),
        children: [
          Text('The hive', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 2),
          Text(
            'All posts you have shared with fellow readers',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          HiveCard(
            onTap: () => showAddPostBottomSheet(context),
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                HexAvatar(initials: user?.initials ?? 'LN', size: 38),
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
                      'Share something with the hive...',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (posts.isEmpty)
            HiveEmptyState(
              title: 'No posts yet',
              subtitle:
                  'Share a book review, favorite quote, or reading thought with the hive.',
              primaryLabel: 'Create your first post',
              onPrimaryTap: () => showAddPostBottomSheet(context),
            )
          else
            ...posts.map(
              (post) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PostCard(
                  post: post,
                  isOwnPost: true,
                  onLikeTap: () => context
                      .read<CommunityBloc>()
                      .add(CommunityPostLikeToggled(post.id)),
                  onCommentTap: () => showPostCommentsSheet(context, post.id),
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
      ),
    );
  }
}
