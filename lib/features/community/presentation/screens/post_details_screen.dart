import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_empty_state.dart';
import '../../../../l10n/app_localizations.dart';
import '../../logic/community_bloc.dart';
import '../widgets/comments_bottom_sheet.dart';
import '../widgets/post_list_item.dart';

/// One post with its comments, opened from an alert or a copied link.
class PostDetailsScreen extends StatefulWidget {
  final String postId;
  const PostDetailsScreen({super.key, required this.postId});

  @override
  State<PostDetailsScreen> createState() => _PostDetailsScreenState();
}

class _PostDetailsScreenState extends State<PostDetailsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<CommunityBloc>().add(CommunityPostRequested(widget.postId));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<CommunityBloc>().state;
    final post = state.findById(widget.postId);

    return Scaffold(
      appBar: HiveAppBar(showBack: true, title: l10n.postTitle),
      body: post == null
          ? state.status.isLoading
              ? const Center(child: CircularProgressIndicator())
              : HiveEmptyState(
                  title: l10n.postNotFound,
                  subtitle: l10n.postNotFoundHelp,
                  primaryLabel: l10n.communityTitle,
                  onPrimaryTap: () => context.go(AppRoutes.community),
                )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                PostListItem(post: post),
                PostComments(postId: post.id),
              ],
            ),
    );
  }
}
