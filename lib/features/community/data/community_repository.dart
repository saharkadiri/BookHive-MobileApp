import '../../../core/database/db_helper.dart';
import '../../../core/models/post_model.dart';
import '../../../core/models/return_result.dart';
import '../../../core/models/user_model.dart';

class CommunityRepository {
  final DbHelper _db;

  CommunityRepository(this._db);

  Future<List<PostModel>> fetchPosts() async {
    await _db.init();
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
      id: 'p_${DateTime.now().microsecondsSinceEpoch}',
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
    );
    _db.posts.insert(0, post);
    await _db.persistAll();
    return ReturnResult.ok(message: 'Post saved on this device.', data: post);
  }

  Future<ReturnResult<PostModel>> editPost({
    required String postId,
    required String text,
    String? taggedBookId,
    String? taggedBookTitle,
    bool? hasPhoto,
    bool? isSpoiler,
  }) async {
    final index = _db.posts.indexWhere((post) => post.id == postId);
    if (index == -1) return const ReturnResult.error('Post not found.');
    final old = _db.posts[index];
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
    _db.posts[index] = updated;
    await _db.persistAll();
    return ReturnResult.ok(
        message: 'Post updated on this device.', data: updated);
  }

  Future<ReturnResult<void>> deletePost(String postId) async {
    _db.posts.removeWhere((post) => post.id == postId);
    await _db.persistAll();
    return const ReturnResult.ok(message: 'Post removed from this device.');
  }

  Future<PostModel> toggleLike(String postId) async {
    final index = _db.posts.indexWhere((post) => post.id == postId);
    if (index == -1) throw StateError('Post not found.');
    final current = _db.posts[index];
    final liked = !current.isLiked;
    final updated = current.copyWith(
      isLiked: liked,
      likesCount: current.likesCount + (liked ? 1 : -1),
    );
    _db.posts[index] = updated;
    await _db.persistAll();
    return updated;
  }

  Future<PostModel> addPostComment({
    required String postId,
    required UserModel author,
    required String text,
  }) async {
    final index = _db.posts.indexWhere((post) => post.id == postId);
    if (index == -1) throw StateError('Post not found.');
    final comment = PostComment(
      id: 'pc_${DateTime.now().microsecondsSinceEpoch}',
      authorName: author.fullName,
      authorInitials: author.initials,
      text: text.trim(),
      timeAgo: 'Just now',
    );
    final post = _db.posts[index];
    final updated = post.copyWith(comments: [...post.comments, comment]);
    _db.posts[index] = updated;
    await _db.persistAll();
    return updated;
  }
}
