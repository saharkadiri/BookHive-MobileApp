import 'package:flutter/material.dart';
import '../models/book_model.dart';
import '../models/post_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../localization/relative_time_localization.dart';
import 'book_cover_art.dart';
import 'hex_avatar.dart';
import 'hive_card.dart';
import 'spoiler_text.dart';

enum PostMenuAction { copyLink, hidePost, reportPost, editPost, deletePost }

class PostCard extends StatelessWidget {
  final PostModel post;

  /// The book the post is about, when the app knows it.
  final BookModel? taggedBook;
  final bool isOwnPost;
  final VoidCallback onLikeTap;
  final VoidCallback onCommentTap;
  final VoidCallback? onBookTagTap;
  final VoidCallback? onAuthorTap;
  final ValueChanged<PostMenuAction>? onMenuSelected;

  const PostCard({
    super.key,
    required this.post,
    this.taggedBook,
    this.isOwnPost = false,
    required this.onLikeTap,
    required this.onCommentTap,
    this.onBookTagTap,
    this.onAuthorTap,
    this.onMenuSelected,
  });

  /// A post that is one quotation looks like a page of a book.
  bool get _isQuote =>
      RegExp(r'^\s*["“«].+["”»]\s*$', dotAll: true).hasMatch(post.text);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return HiveCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: onAuthorTap,
                  borderRadius: BorderRadius.circular(10),
                  child: Row(
                    children: [
                      HexAvatar(
                        initials: post.authorInitials,
                        size: 38,
                        imageUrl: post.authorAvatarUrl,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              post.authorName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              [
                                localizedRelativeTime(l10n, post.timeAgo),
                                if (isOwnPost) l10n.youLabel,
                              ].join(' · '),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              PopupMenuButton<PostMenuAction>(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: context.borderColor),
                ),
                color: context.cardColor,
                onSelected: (action) => onMenuSelected?.call(action),
                itemBuilder: (ctx) => [
                  PopupMenuItem(
                    value: PostMenuAction.copyLink,
                    child: Row(
                      children: [
                        const Icon(Icons.link_rounded, size: 18),
                        const SizedBox(width: 10),
                        Text(l10n.copyLink),
                      ],
                    ),
                  ),
                  if (isOwnPost) ...[
                    PopupMenuItem(
                      value: PostMenuAction.editPost,
                      child: Row(
                        children: [
                          const Icon(Icons.edit_outlined, size: 18),
                          const SizedBox(width: 10),
                          Text(l10n.editPost),
                        ],
                      ),
                    ),
                    const PopupMenuDivider(),
                    PopupMenuItem(
                      value: PostMenuAction.deletePost,
                      child: Row(
                        children: [
                          const Icon(Icons.delete_outline_rounded,
                              size: 18, color: AppColors.danger),
                          const SizedBox(width: 10),
                          Text(
                            l10n.deletePost,
                            style: const TextStyle(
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
                          const Icon(Icons.visibility_off_outlined, size: 18),
                          const SizedBox(width: 10),
                          Text(l10n.hidePost),
                        ],
                      ),
                    ),
                    const PopupMenuDivider(),
                    PopupMenuItem(
                      value: PostMenuAction.reportPost,
                      child: Row(
                        children: [
                          const Icon(Icons.flag_outlined,
                              size: 18, color: AppColors.danger),
                          const SizedBox(width: 10),
                          Text(
                            l10n.reportPost,
                            style: const TextStyle(
                              color: AppColors.danger,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
                icon: Icon(Icons.more_horiz_rounded,
                    color: context.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SpoilerText(
            text: post.text,
            hideAll: post.isSpoiler,
            isQuote: _isQuote,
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
            const SizedBox(height: 12),
            _TaggedBook(
              title: post.taggedBookTitle!,
              book: taggedBook,
              onTap: onBookTagTap,
            ),
          ],
          const SizedBox(height: 4),
          Row(
            children: [
              InkWell(
                onTap: onLikeTap,
                key: ValueKey('like_${post.id}'),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                  child: Row(
                    children: [
                      Icon(
                        post.isLiked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 19,
                        color: post.isLiked
                            ? AppColors.danger
                            : context.accentText,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${post.likesCount}',
                        semanticsLabel: l10n.likesCount(post.likesCount),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: context.textPrimary,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              InkWell(
                onTap: onCommentTap,
                key: ValueKey('comments_${post.id}'),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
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
                        semanticsLabel:
                            l10n.commentsCount(post.comments.length),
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

/// The book a post is about, with its cover.
class _TaggedBook extends StatelessWidget {
  final String title;
  final BookModel? book;
  final VoidCallback? onTap;
  const _TaggedBook({required this.title, this.book, this.onTap});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final book = this.book;
    return HiveCard(
      onTap: onTap,
      color: context.surfaceAltColor,
      borderRadius: 12,
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          if (book != null)
            ExcludeSemantics(
              child: BookCoverArt.book(book, width: 40, height: 60),
            )
          else
            Icon(Icons.menu_book_rounded, color: context.accentText),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium,
                ),
                if (book != null)
                  Text(
                    AppLocalizations.of(context).byAuthor(book.author),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall,
                  ),
              ],
            ),
          ),
          if (onTap != null)
            Icon(Icons.chevron_right_rounded, color: context.textSecondary),
        ],
      ),
    );
  }
}
