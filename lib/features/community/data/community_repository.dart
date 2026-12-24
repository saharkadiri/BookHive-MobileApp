import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/post_model.dart';
import '../../../core/models/return_result.dart';
import '../../../core/services/media_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/network_errors.dart';

class CommunityRepository {
  final SupabaseClient _supabase;
  final MediaService _media;

  CommunityRepository(this._supabase, this._media);

  Future<List<PostModel>> fetchPosts() => _loadPosts();

  Future<PostModel?> fetchPost(String id) async =>
      (await _loadPosts(onlyId: id)).firstOrNull;

  Future<Set<String>> fetchHiddenPostIds() async {
    if (_supabase.auth.currentUser == null) return const {};
    final rows = await _supabase.from('hidden_posts').select('post_id');
    return {for (final row in rows) row['post_id'] as String};
  }

  Future<List<PostModel>> _loadPosts({String? onlyId}) async {
    var query = _supabase.from('community_posts').select();
    if (onlyId != null) query = query.eq('id', onlyId);
    final rows =
        await query.order('created_at', ascending: false).limit(100);
    if (rows.isEmpty) return const [];

    final postIds = [for (final row in rows) row['id'] as String];
    final bookIds = {
      for (final row in rows)
        if (row['tagged_book_id'] != null) row['tagged_book_id'] as String,
    };
    final [comments, likes, books, readers] = await Future.wait([
      _supabase
          .from('community_comments')
          .select()
          .inFilter('post_id', postIds)
          .order('created_at', ascending: true),
      _supabase
          .from('community_post_likes')
          .select('post_id, user_id')
          .inFilter('post_id', postIds),
      _supabase
          .from('books')
          .select('id, title')
          .inFilter('id', bookIds.toList()),
      _supabase.from('public_profiles').select('id, full_name, avatar_url'),
    ]);

    final titles = {for (final row in books) row['id']: row['title'] as String};
    final readersById = {for (final row in readers) row['id']: row};
    String nameOf(Object? id) =>
        readersById[id]?['full_name'] as String? ?? 'BookHive Reader';
    final userId = _supabase.auth.currentUser?.id;

    return List.unmodifiable(rows.map((row) {
      final likers = [
        for (final like in likes)
          if (like['post_id'] == row['id']) like['user_id'],
      ];
      final author = nameOf(row['author_id']);
      return PostModel(
        id: row['id'] as String,
        authorId: row['author_id'] as String,
        authorName: author,
        authorInitials: initialsOf(author),
        authorAvatarUrl:
            readersById[row['author_id']]?['avatar_url'] as String?,
        timeAgo: timeAgoLabel(parseDate(row['created_at'])),
        text: row['text'] as String,
        taggedBookId: row['tagged_book_id'] as String?,
        taggedBookTitle: titles[row['tagged_book_id']],
        isSpoiler: row['is_spoiler'] as bool? ?? false,
        photoUrl: row['photo_url'] as String?,
        likesCount: likers.length,
        isLiked: likers.contains(userId),
        comments: [
          for (final comment in comments)
            if (comment['post_id'] == row['id'])
              PostComment(
                id: comment['id'] as String,
                authorId: comment['author_id'] as String,
                authorName: nameOf(comment['author_id']),
                authorInitials: initialsOf(nameOf(comment['author_id'])),
                text: comment['text'] as String,
                timeAgo: timeAgoLabel(parseDate(comment['created_at'])),
              ),
        ],
      );
    }));
  }

  Future<ReturnResult<PostModel>> createPost({
    required String text,
    String? taggedBookId,
    PickedPhoto? photo,
    bool isSpoiler = false,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return const ReturnResult.error('Sign in to publish a post.');
    }
    if (text.trim().isEmpty) {
      return const ReturnResult.error('A post cannot be empty.');
    }
    String? photoUrl;
    try {
      if (photo != null) photoUrl = await _upload(userId, photo);
      final row = await _supabase
          .from('community_posts')
          .insert({
            'author_id': userId,
            'text': text.trim(),
            'tagged_book_id': taggedBookId,
            'is_spoiler': isSpoiler,
            'photo_url': photoUrl,
          })
          .select('id')
          .single();
      return ReturnResult.ok(
        message: 'Posted to the hive.',
        data: await fetchPost(row['id'] as String),
      );
    } on Exception catch (error) {
      await _removePhoto(photoUrl);
      return ReturnResult.error(errorMessage(error));
    }
  }

  Future<ReturnResult<PostModel>> editPost({
    required PostModel post,
    required String text,
    String? taggedBookId,
    PickedPhoto? photo,
    bool removePhoto = false,
    bool isSpoiler = false,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return const ReturnResult.error('Sign in to edit a post.');
    }
    if (text.trim().isEmpty) {
      return const ReturnResult.error('A post cannot be empty.');
    }
    String? newPhotoUrl;
    try {
      if (photo != null) newPhotoUrl = await _upload(userId, photo);
      await _supabase
          .from('community_posts')
          .update({
            'text': text.trim(),
            'tagged_book_id': taggedBookId,
            'is_spoiler': isSpoiler,
            'photo_url': newPhotoUrl ?? (removePhoto ? null : post.photoUrl),
          })
          .eq('id', post.id)
          .eq('author_id', userId)
          .select('id')
          .single();
      if (newPhotoUrl != null || removePhoto) await _removePhoto(post.photoUrl);
      return ReturnResult.ok(
        message: 'Post updated.',
        data: await fetchPost(post.id),
      );
    } on Exception catch (error) {
      await _removePhoto(newPhotoUrl);
      return ReturnResult.error(errorMessage(error));
    }
  }

  Future<ReturnResult<void>> deletePost(PostModel post) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return const ReturnResult.error('Sign in to delete a post.');
    }
    try {
      await _supabase
          .from('community_posts')
          .delete()
          .eq('id', post.id)
          .eq('author_id', userId)
          .select('id')
          .single();
      await _removePhoto(post.photoUrl);
      return const ReturnResult.ok(message: 'Post deleted.');
    } on Exception catch (error) {
      return ReturnResult.error(errorMessage(error));
    }
  }

  Future<ReturnResult<void>> setLiked(
    String postId, {
    required bool isLiked,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return const ReturnResult.error('Sign in to like a post.');
    }
    final likes = _supabase.from('community_post_likes');
    return _run(
      () => isLiked
          ? likes.insert({'post_id': postId, 'user_id': userId})
          : likes.delete().eq('post_id', postId).eq('user_id', userId),
    );
  }

  Future<ReturnResult<PostModel>> addPostComment({
    required String postId,
    required String text,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return const ReturnResult.error('Sign in to comment.');
    if (text.trim().isEmpty) {
      return const ReturnResult.error('A comment cannot be empty.');
    }
    return _changeComments(
      postId,
      () => _supabase.from('community_comments').insert({
        'post_id': postId,
        'author_id': userId,
        'text': text.trim(),
      }),
    );
  }

  Future<ReturnResult<PostModel>> deletePostComment({
    required String postId,
    required String commentId,
  }) =>
      _changeComments(
        postId,
        () => _supabase.from('community_comments').delete().eq('id', commentId),
      );

  Future<ReturnResult<void>> setHidden(
    String postId, {
    required bool isHidden,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return const ReturnResult.error('Sign in first.');
    final hidden = _supabase.from('hidden_posts');
    return _run(
      () => isHidden
          ? hidden.upsert(
              {'post_id': postId, 'user_id': userId},
              onConflict: 'user_id,post_id',
            )
          : hidden.delete().eq('post_id', postId).eq('user_id', userId),
    );
  }

  Future<ReturnResult<void>> reportPost(String postId, String reason) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return const ReturnResult.error('Sign in first.');
    return _run(
      () => _supabase.from('community_post_reports').upsert(
        {'post_id': postId, 'reporter_id': userId, 'reason': reason},
        onConflict: 'post_id,reporter_id',
        ignoreDuplicates: true,
      ),
    );
  }

  Future<ReturnResult<PostModel>> _changeComments(
    String postId,
    Future<void> Function() change,
  ) async {
    try {
      await change();
      return ReturnResult.ok(data: await fetchPost(postId));
    } on Exception catch (error) {
      return ReturnResult.error(errorMessage(error));
    }
  }

  Future<ReturnResult<void>> _run(Future<void> Function() action) async {
    try {
      await action();
      return const ReturnResult.ok();
    } on Exception catch (error) {
      return ReturnResult.error(errorMessage(error));
    }
  }

  Future<String> _upload(String userId, PickedPhoto photo) => _media.upload(
        bucket: MediaService.postMedia,
        userId: userId,
        photo: photo,
      );

  Future<void> _removePhoto(String? url) =>
      _media.remove(bucket: MediaService.postMedia, url: url);
}
