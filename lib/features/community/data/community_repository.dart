import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/post_model.dart';
import '../../../core/models/return_result.dart';
import '../../../core/models/user_model.dart';

class CommunityRepository {
  final SupabaseClient _supabase;

  CommunityRepository(this._supabase);

  Future<List<PostModel>> fetchPosts() async {
    final rows = await _supabase
        .from('community_posts')
        .select()
        .order('created_at', ascending: false);
    if (rows.isEmpty) return const [];

    final postIds = rows.map((row) => row['id'] as String).toList();
    final comments = await _supabase
        .from('community_comments')
        .select()
        .inFilter('post_id', postIds)
        .order('created_at');
    final likes = await _supabase
        .from('community_post_likes')
        .select('post_id, user_id')
        .inFilter('post_id', postIds);
    final taggedBookIds = rows
        .map((row) => row['tagged_book_id'] as String?)
        .whereType<String>()
        .toSet()
        .toList();
    final taggedBooks = taggedBookIds.isEmpty
        ? <Map<String, dynamic>>[]
        : await _supabase
            .from('books')
            .select('id, title')
            .inFilter('id', taggedBookIds);
    final bookTitles = {
      for (final book in taggedBooks)
        book['id'] as String: book['title'] as String,
    };

    final authorIds = <String>{
      ...rows.map((row) => row['author_id'] as String),
      ...comments.map((row) => row['author_id'] as String),
    };
    final profiles = await _supabase
        .from('public_profiles')
        .select('id, full_name')
        .inFilter('id', authorIds.toList());
    final profilesById = {
      for (final profile in profiles)
        profile['id'] as String: profile['full_name'] as String? ?? '',
    };

    final commentsByPost = <String, List<PostComment>>{};
    for (final row in comments) {
      final authorName = profilesById[row['author_id']] ?? 'BookHive Reader';
      final comment = PostComment(
        id: row['id'] as String,
        authorName: authorName,
        authorInitials: _initials(authorName),
        text: row['text'] as String,
        timeAgo: _timeAgo(row['created_at']),
      );
      commentsByPost
          .putIfAbsent(row['post_id'] as String, () => [])
          .add(comment);
    }

    final likesByPost = <String, List<String>>{};
    for (final row in likes) {
      likesByPost
          .putIfAbsent(row['post_id'] as String, () => [])
          .add(row['user_id'] as String);
    }
    final currentUserId = _supabase.auth.currentUser?.id;
    final likedPostIds = currentUserId == null
        ? <String>{}
        : likes
            .where((row) => row['user_id'] == currentUserId)
            .map((row) => row['post_id'] as String)
            .toSet();

    return List.unmodifiable(rows.map((row) {
      final authorName = profilesById[row['author_id']] ?? 'BookHive Reader';
      final postLikes = likesByPost[row['id']] ?? const <String>[];
      return PostModel(
        id: row['id'] as String,
        authorId: row['author_id'] as String,
        authorName: authorName,
        authorInitials: _initials(authorName),
        timeAgo: _timeAgo(row['created_at']),
        text: row['text'] as String,
        taggedBookId: row['tagged_book_id'] as String?,
        taggedBookTitle: bookTitles[row['tagged_book_id']],
        isSpoiler: row['is_spoiler'] as bool? ?? false,
        photoUrl: row['photo_url'] as String?,
        likesCount: postLikes.length,
        isLiked: likedPostIds.contains(row['id'] as String),
        comments: commentsByPost[row['id']] ?? const [],
      );
    }));
  }

  Future<ReturnResult<PostModel>> createPost({
    required UserModel author,
    required String text,
    String? taggedBookId,
    String? taggedBookTitle,
    Uint8List? photoBytes,
    String? photoExtension,
    String? photoContentType,
    bool isSpoiler = false,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null || userId != author.id) {
      return const ReturnResult.error('Sign in to publish a post.');
    }
    if (text.trim().isEmpty) {
      return const ReturnResult.error('A post cannot be empty.');
    }

    String? uploadedPath;
    try {
      final photoUrl = photoBytes == null
          ? null
          : await _uploadPostPhoto(
              userId: userId,
              bytes: photoBytes,
              extension: photoExtension!,
              contentType: photoContentType!,
            );
      if (photoBytes != null) {
        uploadedPath = _storagePathFromUrl(photoUrl!);
      }

      final inserted = await _supabase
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
      final post = await _fetchPost(inserted['id'] as String);
      return ReturnResult.ok(message: 'Posted to the hive.', data: post);
    } on PostgrestException catch (error) {
      final cleanupError = await _removeUploadedPhoto(uploadedPath);
      return ReturnResult.error(_errorWithCleanup(error.message, cleanupError));
    } on StorageException catch (error) {
      return ReturnResult.error(error.message);
    } on AuthException catch (error) {
      return ReturnResult.error(error.message);
    } on Exception catch (error) {
      final cleanupError = await _removeUploadedPhoto(uploadedPath);
      return ReturnResult.error(
          _errorWithCleanup(error.toString(), cleanupError));
    }
  }

  Future<ReturnResult<PostModel>> editPost({
    required String postId,
    required String text,
    String? taggedBookId,
    String? taggedBookTitle,
    Uint8List? photoBytes,
    String? photoExtension,
    String? photoContentType,
    bool removePhoto = false,
    bool? isSpoiler,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return const ReturnResult.error('Sign in to edit a post.');
    }
    if (text.trim().isEmpty) {
      return const ReturnResult.error('A post cannot be empty.');
    }

    String? uploadedPath;
    try {
      final old = await _supabase
          .from('community_posts')
          .select('photo_url')
          .eq('id', postId)
          .eq('author_id', userId)
          .single();
      String? photoUrl = old['photo_url'] as String?;
      if (removePhoto) photoUrl = null;
      if (photoBytes != null) {
        photoUrl = await _uploadPostPhoto(
          userId: userId,
          bytes: photoBytes,
          extension: photoExtension!,
          contentType: photoContentType!,
        );
        uploadedPath = _storagePathFromUrl(photoUrl);
      }

      await _supabase
          .from('community_posts')
          .update({
            'text': text.trim(),
            'tagged_book_id': taggedBookId,
            'is_spoiler': isSpoiler ?? false,
            'photo_url': photoUrl,
          })
          .eq('id', postId)
          .eq('author_id', userId)
          .select('id')
          .single();
      final post = await _fetchPost(postId);
      return ReturnResult.ok(message: 'Post updated.', data: post);
    } on PostgrestException catch (error) {
      final cleanupError = await _removeUploadedPhoto(uploadedPath);
      return ReturnResult.error(_errorWithCleanup(error.message, cleanupError));
    } on StorageException catch (error) {
      return ReturnResult.error(error.message);
    } on AuthException catch (error) {
      return ReturnResult.error(error.message);
    } on Exception catch (error) {
      final cleanupError = await _removeUploadedPhoto(uploadedPath);
      return ReturnResult.error(
          _errorWithCleanup(error.toString(), cleanupError));
    }
  }

  Future<ReturnResult<void>> deletePost(String postId) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return const ReturnResult.error('Sign in to delete a post.');
    }
    try {
      await _supabase
          .from('community_posts')
          .delete()
          .eq('id', postId)
          .eq('author_id', userId)
          .select('id')
          .single();
      return const ReturnResult.ok(message: 'Post deleted.');
    } on PostgrestException catch (error) {
      return ReturnResult.error(error.message);
    } on AuthException catch (error) {
      return ReturnResult.error(error.message);
    } on Exception catch (error) {
      return ReturnResult.error(error.toString());
    }
  }

  Future<ReturnResult<PostModel>> toggleLike(String postId) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return const ReturnResult.error('Sign in to like a post.');
    }
    try {
      final existing = await _supabase
          .from('community_post_likes')
          .select('post_id')
          .eq('post_id', postId)
          .eq('user_id', userId)
          .maybeSingle();
      if (existing == null) {
        await _supabase.from('community_post_likes').insert({
          'post_id': postId,
          'user_id': userId,
        });
      } else {
        await _supabase
            .from('community_post_likes')
            .delete()
            .eq('post_id', postId)
            .eq('user_id', userId);
      }
      return ReturnResult.ok(
        message: 'Post reaction saved.',
        data: await _fetchPost(postId),
      );
    } on PostgrestException catch (error) {
      return ReturnResult.error(error.message);
    } on AuthException catch (error) {
      return ReturnResult.error(error.message);
    } on Exception catch (error) {
      return ReturnResult.error(error.toString());
    }
  }

  Future<ReturnResult<PostModel>> addPostComment({
    required String postId,
    required UserModel author,
    required String text,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null || userId != author.id) {
      return const ReturnResult.error('Sign in to comment.');
    }
    if (text.trim().isEmpty) {
      return const ReturnResult.error('A comment cannot be empty.');
    }
    try {
      await _supabase.from('community_comments').insert({
        'post_id': postId,
        'author_id': userId,
        'text': text.trim(),
      });
      return ReturnResult.ok(
        message: 'Comment added.',
        data: await _fetchPost(postId),
      );
    } on PostgrestException catch (error) {
      return ReturnResult.error(error.message);
    } on AuthException catch (error) {
      return ReturnResult.error(error.message);
    } on Exception catch (error) {
      return ReturnResult.error(error.toString());
    }
  }

  Future<PostModel> _fetchPost(String postId) async {
    final posts = await fetchPosts();
    return posts.firstWhere(
      (post) => post.id == postId,
      orElse: () => throw StateError('The saved post could not be loaded.'),
    );
  }

  Future<String> _uploadPostPhoto({
    required String userId,
    required Uint8List bytes,
    required String extension,
    required String contentType,
  }) async {
    final path = '$userId/${DateTime.now().microsecondsSinceEpoch}.$extension';
    await _supabase.storage.from('community-post-media').uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: contentType,
            upsert: false,
          ),
        );
    return _supabase.storage.from('community-post-media').getPublicUrl(path);
  }

  Future<String?> _removeUploadedPhoto(String? path) async {
    if (path == null) return null;
    try {
      await _supabase.storage.from('community-post-media').remove([path]);
      return null;
    } on StorageException catch (error) {
      return error.message;
    }
  }

  String _storagePathFromUrl(String url) {
    final segments = Uri.parse(url).pathSegments;
    final bucketIndex = segments.indexOf('community-post-media');
    if (bucketIndex == -1 || bucketIndex + 1 >= segments.length) {
      throw const FormatException('Could not resolve the uploaded photo path.');
    }
    return segments.skip(bucketIndex + 1).join('/');
  }

  String _errorWithCleanup(String error, String? cleanupError) => cleanupError ==
          null
      ? error
      : '$error (The uploaded image also could not be removed: $cleanupError)';

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'BH';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String _timeAgo(dynamic value) {
    final createdAt = DateTime.tryParse(value?.toString() ?? '');
    if (createdAt == null) return '';
    final elapsed = DateTime.now().toUtc().difference(createdAt.toUtc());
    if (elapsed.inMinutes < 1) return 'Just now';
    if (elapsed.inHours < 1) return '${elapsed.inMinutes}m ago';
    if (elapsed.inDays < 1) return '${elapsed.inHours}h ago';
    if (elapsed.inDays < 7) return '${elapsed.inDays}d ago';
    return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
  }
}
