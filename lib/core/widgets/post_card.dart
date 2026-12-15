import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/post_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../localization/relative_time_localization.dart';
import 'hex_avatar.dart';
import 'hive_card.dart';

enum PostMenuAction { copyLink, hidePost, reportPost, editPost, deletePost }

/// Reusable Community Post Card shared across Community Feed (36),
/// Profile (40), and Your Posts (54-56), with working 3-dots menu & spoiler blur.
class PostCard extends StatefulWidget {
  final PostModel post;
  final bool isOwnPost;
  final VoidCallback onLikeTap;
  final VoidCallback onCommentTap;
  final VoidCallback? onBookTagTap;
  final ValueChanged<PostMenuAction>? onMenuSelected;

  const PostCard({
    super.key,
    required this.post,
    this.isOwnPost = false,
    required this.onLikeTap,
    required this.onCommentTap,
    this.onBookTagTap,
    this.onMenuSelected,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  bool _spoilerRevealed = false;

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final l10n = AppLocalizations.of(context);
    final blurSpoiler = post.isSpoiler && !_spoilerRevealed;

    return HiveCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              HexAvatar(initials: post.authorInitials, size: 38),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.authorName,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    Text(
                      localizedRelativeTime(l10n, post.timeAgo),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              PopupMenuButton<PostMenuAction>(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: context.borderColor),
                ),
                color: context.cardColor,
                onSelected: (action) => widget.onMenuSelected?.call(action),
                itemBuilder: (ctx) => [
                  PopupMenuItem(
                    value: PostMenuAction.copyLink,
                    child: Row(
                      children: [
                        Icon(Icons.link_rounded, size: 18),
                        SizedBox(width: 10),
                        Text(l10n.copyLink),
                      ],
                    ),
                  ),
                  if (widget.isOwnPost) ...[
                    PopupMenuItem(
                      value: PostMenuAction.editPost,
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 18),
                          SizedBox(width: 10),
                          Text(l10n.editPost),
                        ],
                      ),
                    ),
                    const PopupMenuDivider(),
                    PopupMenuItem(
                      value: PostMenuAction.deletePost,
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline_rounded,
                              size: 18, color: AppColors.danger),
                          SizedBox(width: 10),
                          Text(
                            l10n.deletePost,
                            style: TextStyle(
                              color: AppColors.danger,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    PopupMenuItem(
                      value: PostMenuAction.hidePost,
                      child: Row(
                        children: [
                          Icon(Icons.visibility_off_outlined, size: 18),
                          SizedBox(width: 10),
                          Text(l10n.hidePost),
                        ],
                      ),
                    ),
                    const PopupMenuDivider(),
                    PopupMenuItem(
                      value: PostMenuAction.reportPost,
                      child: Row(
                        children: [
                          Icon(Icons.flag_outlined,
                              size: 18, color: AppColors.danger),
                          SizedBox(width: 10),
                          Text(
                            l10n.reportPost,
                            style: TextStyle(
                              color: AppColors.danger,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
                child: Container(
                  width: 32,
                  height: 26,
                  decoration: BoxDecoration(
                    color: AppColors.honey,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.more_horiz_rounded,
                    size: 18,
                    color: AppColors.espresso,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (blurSpoiler)
            GestureDetector(
              onTap: () => setState(() => _spoilerRevealed = true),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                    child: Text(
                      post.text,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.espresso.withAlpha(220),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      AppLocalizations.of(context).spoilerReveal,
                      style: TextStyle(
                        color: AppColors.honey,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Text(
              post.text,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          if (post.photoUrl != null && post.photoUrl!.isNotEmpty) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                post.photoUrl!,
                width: double.infinity,
                height: 220,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  height: 120,
                  width: double.infinity,
                  color: context.surfaceAltColor,
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.broken_image_outlined,
                    color: AppColors.honeyDark,
                  ),
                ),
              ),
            ),
          ],
          if (post.taggedBookTitle != null) ...[
            const SizedBox(height: 10),
            InkWell(
              onTap: widget.onBookTagTap,
              borderRadius: BorderRadius.circular(99),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.honeySoft,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.menu_book_rounded,
                        size: 14, color: AppColors.espresso),
                    const SizedBox(width: 5),
                    Text(
                      post.taggedBookTitle!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.espresso,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              InkWell(
                onTap: widget.onLikeTap,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                  child: Row(
                    children: [
                      Icon(
                        post.isLiked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 19,
                        color: post.isLiked
                            ? AppColors.danger
                            : AppColors.honeyDark,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${post.likesCount}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: context.textPrimary,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 18),
              InkWell(
                onTap: widget.onCommentTap,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                  child: Row(
                    children: [
                      Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 18,
                        color: context.textSecondary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${post.comments.length}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: context.textPrimary,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
