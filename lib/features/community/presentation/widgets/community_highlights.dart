import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/models/post_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../logic/community_bloc.dart';

/// The newest posts of the community, for the home page. Posts with spoilers
/// are left out.
class CommunityHighlights extends StatelessWidget {
  const CommunityHighlights({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final posts = context
        .watch<CommunityBloc>()
        .state
        .visiblePosts
        .where((post) => !post.isSpoiler && !post.text.contains('||'))
        .take(5)
        .toList();
    if (posts.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: HiveSectionHeader(
            title: l10n.communityTitle,
            actionLabel: l10n.seeAll,
            onActionTap: () => context.go(AppRoutes.community),
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [for (final post in posts) _PostNote(post: post)],
            ),
          ),
        ),
        const SizedBox(height: 22),
      ],
    );
  }
}

class _PostNote extends StatelessWidget {
  final PostModel post;
  const _PostNote({required this.post});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SizedBox(
      width: 256,
      child: HiveCard(
        onTap: () => context.push(AppRoutes.postDetailsPath(post.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                post.text,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: text.bodyMedium,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                HexAvatar(
                  initials: post.authorInitials,
                  size: 30,
                  imageUrl: post.authorAvatarUrl,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.authorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleSmall,
                      ),
                      if (post.taggedBookTitle != null)
                        Text(
                          post.taggedBookTitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall
                              ?.copyWith(color: context.accentText),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
