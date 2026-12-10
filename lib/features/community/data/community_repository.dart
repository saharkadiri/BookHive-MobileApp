import '../../../core/database/db_helper.dart';
import '../../../core/models/post_model.dart';
import '../../../core/models/return_result.dart';
import '../../../core/models/user_model.dart';
import '../../../core/services/api_client.dart';

/// Repository managing community posts, likes, and comments.
class CommunityRepository {
  final DbHelper _db;
  final ApiClient _api;

  CommunityRepository(this._db, this._api);

  Future<List<PostModel>> fetchPosts() async {
    await _db.init();
    try {
      final res = await _api.getJson('/api/posts');
      final remote = (res['posts'] as List<dynamic>)
          .map((e) => PostModel.fromJson(e as Map<String, dynamic>))
          .toList();
      if (remote.isNotEmpty) {
        _db.posts
          ..clear()
          ..addAll(remote);
        await _db.persistAll();
      }
    } catch (_) {}
    return List.unmodifiable(_db.posts);
  }

  Future<ReturnResult<PostModel>> createPost({
    required UserModel author,
    required String text,
    String? taggedBookId,
    String? taggedBookTitle,
    bool hasPhoto = false,
    bool isSpoiler = false,
  }) async {
    final post = PostModel(
      id: 'p_${DateTime.now().millisecondsSinceEpoch}',
      authorId: author.id,
      authorName: author.fullName,
      authorInitials: author.initials,
      timeAgo: 'Just now · You',
      text: text.trim(),
      taggedBookId: taggedBookId,
      taggedBookTitle: taggedBookTitle,
      hasPhotoPlaceholder: hasPhoto,
      photoCaption: hasPhoto ? 'Reading snapshot attached' : null,
      isSpoiler: isSpoiler,
      likesCount: 0,
    );
    _db.posts.insert(0, post);
    await _db.persistAll();

    try {
      final res = await _api.postJson('/api/posts', {
        'id': post.id,
        'authorId': author.id,
        'authorName': author.fullName,
        'authorInitials': author.initials,
        'text': text.trim(),
        'taggedBookId': taggedBookId,
        'taggedBookTitle': taggedBookTitle,
        'hasPhoto': hasPhoto,
        'isSpoiler': isSpoiler,
      });
      final synced = PostModel.fromJson(res['post'] as Map<String, dynamic>);
      final idx = _db.posts.indexWhere((p) => p.id == post.id);
      if (idx != -1) {
        _db.posts[idx] = synced;
        await _db.persistAll();
      }
      return ReturnResult.ok(message: 'Posted to the hive!', data: synced);
    } catch (_) {
      await _db.enqueueMutation(
        type: 'post_create',
        payload: {
          'id': post.id,
          'authorId': author.id,
          'authorName': author.fullName,
          'authorInitials': author.initials,
          'text': text.trim(),
          'taggedBookId': taggedBookId,
          'taggedBookTitle': taggedBookTitle,
          'hasPhoto': hasPhoto,
          'isSpoiler': isSpoiler,
        },
      );
      return ReturnResult.ok(
        message: 'Post saved locally!',
        data: post,
      );
    }
  }

  Future<ReturnResult<PostModel>> editPost({
    required String postId,
    required String text,
    String? taggedBookId,
    String? taggedBookTitle,
    bool? hasPhoto,
    bool? isSpoiler,
  }) async {
    final idx = _db.posts.indexWhere((p) => p.id == postId);
    if (idx == -1) return const ReturnResult.error('Post not found.');
    final old = _db.posts[idx];
    final updated = PostModel(
      id: old.id,
      authorId: old.authorId,
      authorName: old.authorName,
      authorInitials: old.authorInitials,
      timeAgo: old.timeAgo,
      text: text.trim(),
      taggedBookId: taggedBookId,
      taggedBookTitle: taggedBookTitle,
      hasPhotoPlaceholder: hasPhoto ?? old.hasPhotoPlaceholder,
      photoCaption: (hasPhoto ?? old.hasPhotoPlaceholder)
          ? 'Reading snapshot attached'
          : null,
      isSpoiler: isSpoiler ?? old.isSpoiler,
      likesCount: old.likesCount,
      isLiked: old.isLiked,
      comments: old.comments,
    );
    _db.posts[idx] = updated;
    await _db.persistAll();

    try {
      await _api.putJson('/api/posts/$postId', {
        'text': text.trim(),
        'taggedBookId': taggedBookId,
        'taggedBookTitle': taggedBookTitle,
        'hasPhoto': hasPhoto ?? old.hasPhotoPlaceholder,
        'isSpoiler': isSpoiler ?? old.isSpoiler,
      });
    } catch (_) {}

    return ReturnResult.ok(message: 'Post updated!', data: updated);
  }

  Future<ReturnResult<void>> deletePost(String postId) async {
    _db.posts.removeWhere((p) => p.id == postId);
    await _db.persistAll();
    try {
      await _api.deleteJson('/api/posts/$postId');
    } catch (_) {}
    return const ReturnResult.ok(message: 'Post deleted.');
  }

  Future<PostModel> toggleLike(String postId) async {
    final idx = _db.posts.indexWhere((p) => p.id == postId);
    if (idx == -1) throw Exception('Post not found');
    final current = _db.posts[idx];
    final nextLiked = !current.isLiked;
    final updated = current.copyWith(
      isLiked: nextLiked,
      likesCount: current.likesCount + (nextLiked ? 1 : -1),
    );
    _db.posts[idx] = updated;
    await _db.persistAll();
    try {
      await _api.postJson('/api/posts/$postId/like', {});
    } catch (_) {}
    return updated;
  }

  Future<PostModel> addPostComment({
    required String postId,
    required UserModel author,
    required String text,
  }) async {
    final idx = _db.posts.indexWhere((p) => p.id == postId);
    if (idx == -1) throw Exception('Post not found');
    final current = _db.posts[idx];
    final comment = PostComment(
      id: 'pc_${DateTime.now().millisecondsSinceEpoch}',
      authorName: author.fullName,
      authorInitials: author.initials,
      text: text.trim(),
      timeAgo: 'Just now',
    );
    final updated = current.copyWith(
      comments: [...current.comments, comment],
    );
    _db.posts[idx] = updated;
    await _db.persistAll();
    try {
      await _api.postJson('/api/posts/$postId/comments', {
        'authorName': author.fullName,
        'authorInitials': author.initials,
        'text': text.trim(),
      });
    } catch (_) {}
    return updated;
  }
}
