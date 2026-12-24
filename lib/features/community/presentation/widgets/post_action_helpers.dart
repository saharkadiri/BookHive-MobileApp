import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/models/post_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/utils/bloc_result.dart';
import '../../../../core/utils/spoiler_markup.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../core/widgets/hive_sheet.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../core/widgets/post_card.dart';
import '../../logic/community_bloc.dart';
import 'add_post_bottom_sheet.dart';
import '../../../../l10n/app_localizations.dart';

Future<void> handlePostMenuAction(
  BuildContext context, {
  required PostModel post,
  required PostMenuAction action,
}) async {
  // Hiding or deleting removes the post card, and its context with it. The
  // navigator stays, so messages and "Undo" still work.
  context = Navigator.of(context).context;
  final l10n = AppLocalizations.of(context);
  switch (action) {
    case PostMenuAction.copyLink:
      final link = AppRoutes.postLink(post.id);
      await Clipboard.setData(ClipboardData(text: link));
      if (context.mounted) {
        MySnackBar.showSuccess(context, l10n.postLinkCopied);
      }
      break;

    case PostMenuAction.hidePost:
      context.read<CommunityBloc>().add(CommunityPostHidden(post.id));
      MySnackBar.showInfo(
        context,
        l10n.postHidden,
        duration: const Duration(seconds: 5),
        actionLabel: l10n.undo,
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

Future<void> _showDeletePostSheet(BuildContext context, PostModel post) async {
  final l10n = AppLocalizations.of(context);
  final text = withoutSpoilers(post.text);
  final preview = text.length > 90 ? '${text.substring(0, 90)}...' : text;
  final confirmed = await MyConfirmationDialog.show(
    context,
    title: l10n.deletePostQuestion,
    message: l10n.deletePostWarning,
    highlightText: '${post.authorName} · "$preview"',
    confirmLabel: l10n.deletePostConfirm,
  );

  if (confirmed && context.mounted) {
    final result = await addAndWait(
      context.read<CommunityBloc>(),
      CommunityPostDeleted(post),
      resultOf: (state) => state.lastResult,
    );
    if (!context.mounted) return;
    if (result.success) {
      MySnackBar.showSuccess(context, l10n.postDeletedSuccess);
    } else {
      MySnackBar.showError(context, l10n.couldNotDeletePost);
    }
  }
}

Future<void> _showReportPostSheet(BuildContext context, PostModel post) async {
  final l10n = AppLocalizations.of(context);
  final reasons = [
    l10n.reportUnmarkedSpoiler,
    l10n.reportSpam,
    l10n.reportHarassment,
    l10n.reportFakeListing,
  ];

  await showHiveSheet<void>(
    context,
    builder: (ctx) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.reportPost, style: Theme.of(ctx).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          l10n.reportPostQuestion,
          style: Theme.of(ctx).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        ...reasons.map(
          (reason) => ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(reason),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () async {
              Navigator.of(ctx).pop();
              final result = await addAndWait(
                context.read<CommunityBloc>(),
                CommunityPostReported(postId: post.id, reason: reason),
                resultOf: (state) => state.lastResult,
              );
              if (!context.mounted) return;
              if (result.success) {
                MySnackBar.showInfo(context, l10n.reportSent);
              } else {
                MySnackBar.showError(context, result.message);
              }
            },
          ),
        ),
      ],
    ),
  );
}
