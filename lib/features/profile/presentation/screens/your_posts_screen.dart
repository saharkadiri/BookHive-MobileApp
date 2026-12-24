import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/models/post_model.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_empty_state.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../../community/logic/community_bloc.dart';
import '../../../community/presentation/widgets/add_post_bottom_sheet.dart';
import '../../../community/presentation/widgets/post_composer_prompt.dart';
import '../../../community/presentation/widgets/post_list_item.dart';

class YourPostsScreen extends StatelessWidget {
  const YourPostsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final userId = context.select((AuthBloc bloc) => bloc.state.user?.id);
    final community = context.watch<CommunityBloc>().state;
    final posts =
        userId == null ? const <PostModel>[] : community.postsByUser(userId);

    return Scaffold(
      appBar: HiveAppBar(showBack: true, title: l10n.yourPostsTitle),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
        children: [
          Text(l10n.communityTitle, style: text.titleLarge),
          const SizedBox(height: 2),
          Text(l10n.yourPostsSubtitle, style: text.bodySmall),
          const SizedBox(height: 14),
          const PostComposerPrompt(),
          const SizedBox(height: 16),
          if (posts.isEmpty)
            HiveEmptyState(
              title: l10n.communityEmptyTitle,
              subtitle: l10n.yourPostsEmpty,
              primaryLabel: l10n.createFirstPost,
              onPrimaryTap: () => showAddPostBottomSheet(context),
            )
          else
            for (final post in posts)
              PostListItem(key: ValueKey(post.id), post: post),
        ],
      ),
    );
  }
}
