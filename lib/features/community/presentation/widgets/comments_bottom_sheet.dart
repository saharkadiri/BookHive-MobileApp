import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/relative_time_localization.dart';
import '../../../../core/models/post_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/bloc_result.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_sheet.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../core/widgets/spoiler_text.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../logic/community_bloc.dart';

Future<void> showPostCommentsSheet(BuildContext context, String postId) {
  return showHiveSheet<void>(
    context,
    builder: (sheetContext) => PostComments(
      postId: postId,
      onAuthorTap: (authorId) {
        Navigator.of(sheetContext).pop();
        context.push(AppRoutes.userInfoPath(authorId));
      },
    ),
  );
}

class PostComments extends StatefulWidget {
  final String postId;
  final ValueChanged<String>? onAuthorTap;
  const PostComments({super.key, required this.postId, this.onAuthorTap});

  @override
  State<PostComments> createState() => _PostCommentsState();
}

class _PostCommentsState extends State<PostComments> {
  final _ctrl = TextEditingController();
  bool _isSending = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _isSending) return;
    setState(() => _isSending = true);
    final result = await addAndWait(
      context.read<CommunityBloc>(),
      CommunityCommentAdded(postId: widget.postId, text: text),
      resultOf: (state) => state.lastResult,
    );
    if (!mounted) return;
    setState(() => _isSending = false);
    if (result.success) {
      _ctrl.clear();
    } else {
      MySnackBar.showError(context, result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final comments = context.select(
      (CommunityBloc bloc) =>
          bloc.state.findById(widget.postId)?.comments ?? const <PostComment>[],
    );
    final userId = context.select((AuthBloc bloc) => bloc.state.user?.id);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.commentsCount(comments.length), style: text.titleLarge),
        const SizedBox(height: 12),
        if (comments.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(l10n.noCommentsYet, style: text.bodySmall),
          ),
        for (final comment in comments)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                HexAvatar(initials: comment.authorInitials, size: 34),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        onTap: comment.authorId == userId
                            ? null
                            : () => widget.onAuthorTap == null
                                ? context.push(
                                    AppRoutes.userInfoPath(comment.authorId),
                                  )
                                : widget.onAuthorTap!(comment.authorId),
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '${comment.authorName}  ',
                                style: text.titleSmall,
                              ),
                              TextSpan(
                                text: localizedRelativeTime(
                                    l10n, comment.timeAgo),
                                style: text.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      SpoilerText(text: comment.text),
                    ],
                  ),
                ),
                if (comment.authorId == userId)
                  IconButton(
                    tooltip: l10n.deleteLabel,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.delete_outline_rounded, size: 19),
                    onPressed: () => context.read<CommunityBloc>().add(
                          CommunityCommentDeleted(
                            postId: widget.postId,
                            commentId: comment.id,
                          ),
                        ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _ctrl,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: InputDecoration(hintText: l10n.writeComment),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: l10n.sendLabel,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.honey,
                foregroundColor: AppColors.espresso,
              ),
              icon: _isSending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_rounded),
              onPressed: _send,
            ),
          ],
        ),
      ],
    );
  }
}
