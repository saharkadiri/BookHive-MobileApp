import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/localization/error_localization.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_empty_state.dart';
import '../../../../l10n/app_localizations.dart';
import '../../logic/community_bloc.dart';
import '../widgets/add_post_bottom_sheet.dart';
import '../widgets/post_composer_prompt.dart';
import '../widgets/post_list_item.dart';

class CommunityFeedScreen extends StatelessWidget {
  const CommunityFeedScreen({super.key});

  Future<void> _refresh(BuildContext context) async {
    final bloc = context.read<CommunityBloc>()
      ..add(const CommunityLoadRequested());
    await bloc.stream.firstWhere((state) => !state.status.isLoading);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: const HiveAppBar(),
      body: BlocBuilder<CommunityBloc, CommunityState>(
        builder: (context, state) {
          final posts = state.visiblePosts;
          return RefreshIndicator(
            onRefresh: () => _refresh(context),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.communityTitle, style: text.headlineMedium),
                          const SizedBox(height: 2),
                          Text(l10n.communitySubtitle, style: text.bodySmall),
                        ],
                      ),
                    ),
                    IconButton.filled(
                      tooltip: l10n.addPostTitle,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.honey,
                        foregroundColor: AppColors.espresso,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => showAddPostBottomSheet(context),
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const PostComposerPrompt(),
                const SizedBox(height: 14),
                if (state.posts.isEmpty && state.status.isLoading)
                  const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (state.posts.isEmpty && state.status.isFailure)
                  HiveEmptyState(
                    title: l10n.couldNotLoad,
                    subtitle: localizedError(l10n, state.errorMessage ?? ''),
                    primaryLabel: l10n.retry,
                    onPrimaryTap: () => _refresh(context),
                  )
                else if (posts.isEmpty)
                  HiveEmptyState(
                    title: l10n.communityEmptyTitle,
                    subtitle: l10n.communityEmptySubtitle,
                  )
                else
                  for (final post in posts)
                    PostListItem(key: ValueKey(post.id), post: post),
              ],
            ),
          );
        },
      ),
    );
  }
}
