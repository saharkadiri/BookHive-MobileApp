import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/models/post_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/widgets/post_card.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../../discovery/logic/book_catalog_bloc.dart';
import '../../logic/community_bloc.dart';
import 'comments_bottom_sheet.dart';
import 'post_action_helpers.dart';

/// A post with all its actions, the same in every list.
class PostListItem extends StatelessWidget {
  final PostModel post;
  const PostListItem({super.key, required this.post});

  @override
  Widget build(BuildContext context) {
    final userId = context.select((AuthBloc bloc) => bloc.state.user?.id);
    final bookId = post.taggedBookId;
    final book = bookId == null
        ? null
        : context.select((BookCatalogBloc b) => b.state.findById(bookId));
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PostCard(
        post: post,
        taggedBook: book,
        isOwnPost: post.authorId == userId,
        onAuthorTap: () => post.authorId == userId
            ? context.go(AppRoutes.profile)
            : context.push(AppRoutes.userInfoPath(post.authorId)),
        onLikeTap: () => context
            .read<CommunityBloc>()
            .add(CommunityPostLikeToggled(post.id)),
        onCommentTap: () => showPostCommentsSheet(context, post.id),
        onBookTagTap: post.taggedBookId == null
            ? null
            : () => context.push(AppRoutes.bookDetailsPath(post.taggedBookId!)),
        onMenuSelected: (action) =>
            handlePostMenuAction(context, post: post, action: action),
      ),
    );
  }
}
