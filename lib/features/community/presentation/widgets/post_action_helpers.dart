import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/models/post_model.dart';
import '../../../../core/widgets/my_confirmation_dialog.dart';
import '../../../../core/widgets/my_snack_bar.dart';
import '../../../../core/widgets/post_card.dart';
import '../../logic/community_bloc.dart';
import 'add_post_bottom_sheet.dart';

Future<void> handlePostMenuAction(
  BuildContext context, {
  required PostModel post,
  required PostMenuAction action,
}) async {
  switch (action) {
    case PostMenuAction.copyLink:
      final link = 'https://bookhive.app/post/${post.id}';
      await Clipboard.setData(ClipboardData(text: link));
      if (context.mounted) {
        MySnackBar.showSuccess(context, 'Post link copied to clipboard');
      }
      break;

    case PostMenuAction.hidePost:
      context.read<CommunityBloc>().add(CommunityPostHidden(post.id));
      MySnackBar.showInfo(
        context,
        'Post hidden from your feed',
        actionLabel: 'Undo',
        onAction: () {
          context.read<CommunityBloc>().add(CommunityPostUnhidden(post.id));
        },
      );
      break;

    case PostMenuAction.reportPost:
      await _showReportPostSheet(context, post);
      break;

    case PostMenuAction.editPost:
      await showAddPostBottomSheet(context, existingPost: post);
      break;

    case PostMenuAction.deletePost:
      await _showDeletePostSheet(context, post);
      break;
  }
}

/// Delete post confirmation guarded by [MyConfirmationDialog].
Future<void> _showDeletePostSheet(BuildContext context, PostModel post) async {
  final preview =
      post.text.length > 90 ? '${post.text.substring(0, 90)}...' : post.text;
  final confirmed = await MyConfirmationDialog.show(
    context,
    title: 'Delete post?',
    message:
        "Your post will be permanently deleted from the hive. This can't be undone.",
    highlightText: '${post.authorName} · "$preview"',
    confirmLabel: 'Delete post',
  );

  if (confirmed && context.mounted) {
    final communityBloc = context.read<CommunityBloc>();
    final previousResult = communityBloc.state.lastResult;
    communityBloc.add(CommunityPostDeleted(post.id));
    final resultState = await communityBloc.stream.firstWhere(
      (state) =>
          !state.status.isLoading &&
          state.lastResult != null &&
          !identical(state.lastResult, previousResult),
    );
    if (!context.mounted) return;
    if (resultState.lastResult?.success == true) {
      MySnackBar.showSuccess(context, resultState.lastResult!.message);
    } else {
      MySnackBar.showError(
        context,
        resultState.lastResult?.message ?? 'Could not delete the post.',
      );
    }
  }
}

Future<void> _showReportPostSheet(BuildContext context, PostModel post) async {
  const reasons = [
    'Unmarked plot spoiler',
    'Spam or self-promotion',
    'Harassment or disrespectful comment',
    'Fake or misleading listing',
  ];

  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Report post', style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Why are you reporting this post? It will also be hidden from your feed.',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            ...reasons.map(
              (reason) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(reason),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  context.read<CommunityBloc>().add(
                        CommunityPostReported(postId: post.id, reason: reason),
                      );
                  Navigator.of(ctx).pop();
                  MySnackBar.showInfo(
                    context,
                    'Post hidden from your feed. Reports are not stored yet.',
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
