import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/my_snack_bar.dart';
import '../../../../core/localization/relative_time_localization.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../logic/community_bloc.dart';

/// Reusable post comments
Future<void> showPostCommentsSheet(BuildContext context, String postId) {
  final ctrl = TextEditingController();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      return Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          MediaQuery.of(ctx).viewInsets.bottom + 16,
        ),
        child: BlocBuilder<CommunityBloc, CommunityState>(
          builder: (context, state) {
            final post = state.posts.firstWhere((p) => p.id == postId);
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Comments (${post.comments.length})',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                if (post.comments.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'No comments yet. Start the discussion!',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 260),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: post.comments.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final c = post.comments[i];
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            HexAvatar(initials: c.authorInitials, size: 32),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(c.authorName,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall),
                                      const SizedBox(width: 6),
                                      Text(
                                          localizedRelativeTime(
                                            AppLocalizations.of(context),
                                            c.timeAgo,
                                          ),
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(c.text,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: ctrl,
                        decoration: const InputDecoration(
                          hintText: 'Write a comment...',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.honey,
                        foregroundColor: AppColors.espresso,
                      ),
                      icon: const Icon(Icons.send_rounded),
                      onPressed: () async {
                        final text = ctrl.text.trim();
                        final user = context.read<AuthBloc>().state.user;
                        if (text.isEmpty || user == null) return;
                        final communityBloc = context.read<CommunityBloc>();
                        final previousResult = communityBloc.state.lastResult;
                        communityBloc.add(
                          CommunityCommentAdded(
                            postId: postId,
                            author: user,
                            text: text,
                          ),
                        );
                        final resultState =
                            await communityBloc.stream.firstWhere(
                          (state) =>
                              !state.status.isLoading &&
                              state.lastResult != null &&
                              !identical(state.lastResult, previousResult),
                        );
                        if (!context.mounted) return;
                        if (resultState.lastResult?.success == true) {
                          ctrl.clear();
                        } else {
                          MySnackBar.showError(
                            context,
                            resultState.lastResult?.message ??
                                'Could not add comment.',
                          );
                        }
                      },
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      );
    },
  );
}
