import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/bloc/async_status.dart';
import '../../../core/models/post_model.dart';
import '../../../core/models/return_result.dart';
import '../../../core/services/media_service.dart';
import '../../../core/utils/network_errors.dart';
import '../data/community_repository.dart';

sealed class CommunityEvent extends Equatable {
  const CommunityEvent();
  @override
  List<Object?> get props => [];
}

final class CommunityLoadRequested extends CommunityEvent {
  final bool reset;
  const CommunityLoadRequested({this.reset = false});
  @override
  List<Object?> get props => [reset];
}

final class CommunityPostRequested extends CommunityEvent {
  final String postId;
  const CommunityPostRequested(this.postId);
  @override
  List<Object?> get props => [postId];
}

final class CommunityPostCreated extends CommunityEvent {
  final String text;
  final String? taggedBookId;
  final PickedPhoto? photo;

  const CommunityPostCreated({
    required this.text,
    this.taggedBookId,
    this.photo,
  });

  @override
  List<Object?> get props => [text, taggedBookId, photo];
}

final class CommunityPostEdited extends CommunityEvent {
  final PostModel post;
  final String text;
  final String? taggedBookId;
  final bool removeBookTag;
  final PickedPhoto? photo;
  final bool removePhoto;

  const CommunityPostEdited({
    required this.post,
    required this.text,
    this.taggedBookId,
    this.removeBookTag = false,
    this.photo,
    this.removePhoto = false,
  });

  @override
  List<Object?> get props => [
        post,
        text,
        taggedBookId,
        removeBookTag,
        photo,
        removePhoto,
      ];
}

final class CommunityPostDeleted extends CommunityEvent {
  final PostModel post;
  const CommunityPostDeleted(this.post);
  @override
  List<Object?> get props => [post];
}

final class CommunityPostHidden extends CommunityEvent {
  final String postId;
  const CommunityPostHidden(this.postId);
  @override
  List<Object?> get props => [postId];
}

final class CommunityPostUnhidden extends CommunityEvent {
  final String postId;
  const CommunityPostUnhidden(this.postId);
  @override
  List<Object?> get props => [postId];
}

final class CommunityPostReported extends CommunityEvent {
  final String postId;
  final String reason;
  const CommunityPostReported({required this.postId, required this.reason});
  @override
  List<Object?> get props => [postId, reason];
}

final class CommunityPostLikeToggled extends CommunityEvent {
  final String postId;
  const CommunityPostLikeToggled(this.postId);
  @override
  List<Object?> get props => [postId];
}

final class CommunityCommentAdded extends CommunityEvent {
  final String postId;
  final String text;
  const CommunityCommentAdded({required this.postId, required this.text});
  @override
  List<Object?> get props => [postId, text];
}

final class CommunityCommentDeleted extends CommunityEvent {
  final String postId;
  final String commentId;
  const CommunityCommentDeleted({
    required this.postId,
    required this.commentId,
  });
  @override
  List<Object?> get props => [postId, commentId];
}

class CommunityState extends Equatable {
  final AsyncStatus status;
  final List<PostModel> posts;
  final Set<String> hiddenPostIds;
  final String? errorMessage;
  final ReturnResult<dynamic>? lastResult;

  const CommunityState({
    this.status = AsyncStatus.initial,
    this.posts = const [],
    this.hiddenPostIds = const {},
    this.errorMessage,
    this.lastResult,
  });

  List<PostModel> get visiblePosts =>
      posts.where((p) => !hiddenPostIds.contains(p.id)).toList();

  List<PostModel> postsByUser(String userId) =>
      posts.where((p) => p.authorId == userId).toList();

  PostModel? findById(String id) {
    for (final post in posts) {
      if (post.id == id) return post;
    }
    return null;
  }

  CommunityState copyWith({
    AsyncStatus? status,
    List<PostModel>? posts,
    Set<String>? hiddenPostIds,
    String? errorMessage,
    ReturnResult<dynamic>? lastResult,
  }) {
    return CommunityState(
      status: status ?? this.status,
      posts: posts ?? this.posts,
      hiddenPostIds: hiddenPostIds ?? this.hiddenPostIds,
      errorMessage: errorMessage,
      lastResult: lastResult,
    );
  }

  @override
  List<Object?> get props =>
      [status, posts, hiddenPostIds, errorMessage, lastResult];
}

class CommunityBloc extends Bloc<CommunityEvent, CommunityState> {
  final CommunityRepository _repository;
  String? _openedPostId;

  CommunityBloc(this._repository) : super(const CommunityState()) {
    on<CommunityLoadRequested>(_onLoad);
    on<CommunityPostRequested>(_onPostRequested);
    on<CommunityPostCreated>(_onCreatePost);
    on<CommunityPostEdited>(_onEditPost);
    on<CommunityPostDeleted>(_onDeletePost);
    on<CommunityPostHidden>(
      (event, emit) => _setHidden(event.postId, true, emit),
    );
    on<CommunityPostUnhidden>(
      (event, emit) => _setHidden(event.postId, false, emit),
    );
    on<CommunityPostReported>(_onReportPost);
    on<CommunityPostLikeToggled>(_onToggleLike);
    on<CommunityCommentAdded>(
      (event, emit) async => _emitPost(
        emit,
        await _repository.addPostComment(
          postId: event.postId,
          text: event.text,
        ),
      ),
    );
    on<CommunityCommentDeleted>(
      (event, emit) async => _emitPost(
        emit,
        await _repository.deletePostComment(
          postId: event.postId,
          commentId: event.commentId,
        ),
      ),
    );
  }

  Future<void> _onLoad(
    CommunityLoadRequested event,
    Emitter<CommunityState> emit,
  ) async {
    emit(state.copyWith(
      status: AsyncStatus.loading,
      posts: event.reset ? const [] : null,
      hiddenPostIds: event.reset ? const {} : null,
    ));
    try {
      final hidden = await _repository.fetchHiddenPostIds();
      final posts = await _repository.fetchPosts();
      final openedId = _openedPostId;
      final opened =
          openedId == null || posts.any((post) => post.id == openedId)
              ? null
              : await _repository.fetchPost(openedId);
      emit(state.copyWith(
        status: AsyncStatus.success,
        posts: [...posts, if (opened != null) opened],
        hiddenPostIds: hidden,
      ));
    } catch (error) {
      emit(state.copyWith(
        status: AsyncStatus.failure,
        errorMessage: errorMessage(error),
      ));
    }
  }

  Future<void> _onPostRequested(
    CommunityPostRequested event,
    Emitter<CommunityState> emit,
  ) async {
    emit(state.copyWith(status: AsyncStatus.loading));
    _openedPostId = null;
    try {
      final post = await _repository.fetchPost(event.postId);
      _openedPostId = post?.id;
      final others = state.posts.where((p) => p.id != event.postId);
      emit(state.copyWith(
        status: AsyncStatus.success,
        posts: post == null
            ? others.toList()
            : state.findById(post.id) == null
                ? [...others, post]
                : _replaced(post),
      ));
    } catch (error) {
      emit(state.copyWith(
        status: AsyncStatus.failure,
        errorMessage: errorMessage(error),
      ));
    }
  }

  Future<void> _onCreatePost(
    CommunityPostCreated event,
    Emitter<CommunityState> emit,
  ) async {
    emit(state.copyWith(status: AsyncStatus.loading));
    final result = await _repository.createPost(
      text: event.text,
      taggedBookId: event.taggedBookId,
      photo: event.photo,
    );
    _emitResult(
      emit,
      result,
      posts: result.data == null ? null : [result.data!, ...state.posts],
    );
  }

  Future<void> _onEditPost(
    CommunityPostEdited event,
    Emitter<CommunityState> emit,
  ) async {
    emit(state.copyWith(status: AsyncStatus.loading));
    _emitPost(
      emit,
      await _repository.editPost(
        post: event.post,
        text: event.text,
        taggedBookId: event.taggedBookId,
        removeBookTag: event.removeBookTag,
        photo: event.photo,
        removePhoto: event.removePhoto,
      ),
    );
  }

  Future<void> _onDeletePost(
    CommunityPostDeleted event,
    Emitter<CommunityState> emit,
  ) async {
    emit(state.copyWith(status: AsyncStatus.loading));
    final result = await _repository.deletePost(event.post);
    _emitResult(
      emit,
      result,
      posts: result.success
          ? state.posts.where((p) => p.id != event.post.id).toList()
          : null,
    );
  }

  Future<void> _setHidden(
    String postId,
    bool isHidden,
    Emitter<CommunityState> emit,
  ) async {
    final before = state.hiddenPostIds;
    emit(state.copyWith(
      hiddenPostIds: isHidden
          ? {...before, postId}
          : before.where((id) => id != postId).toSet(),
    ));
    final result = await _repository.setHidden(postId, isHidden: isHidden);
    if (!result.success) {
      emit(state.copyWith(hiddenPostIds: before, lastResult: result));
    }
  }

  Future<void> _onReportPost(
    CommunityPostReported event,
    Emitter<CommunityState> emit,
  ) async {
    final result = await _repository.reportPost(event.postId, event.reason);
    if (result.success) await _setHidden(event.postId, true, emit);
    _emitResult(emit, result);
  }

  Future<void> _onToggleLike(
    CommunityPostLikeToggled event,
    Emitter<CommunityState> emit,
  ) async {
    final post = state.findById(event.postId);
    if (post == null) return;
    emit(state.copyWith(
      posts: _replaced(post.copyWith(
        isLiked: !post.isLiked,
        likesCount: post.likesCount + (post.isLiked ? -1 : 1),
      )),
    ));
    final result = await _repository.setLiked(post.id, isLiked: !post.isLiked);
    if (!result.success) {
      emit(state.copyWith(
        posts: _replaced(post),
        errorMessage: result.message,
        lastResult: result,
      ));
    }
  }

  void _emitPost(
    Emitter<CommunityState> emit,
    ReturnResult<PostModel> result,
  ) =>
      _emitResult(
        emit,
        result,
        posts: result.data == null ? null : _replaced(result.data!),
      );

  void _emitResult(
    Emitter<CommunityState> emit,
    ReturnResult<dynamic> result, {
    List<PostModel>? posts,
  }) {
    emit(state.copyWith(
      status: result.success ? AsyncStatus.success : AsyncStatus.failure,
      posts: posts,
      errorMessage: result.success ? null : result.message,
      lastResult: result,
    ));
  }

  List<PostModel> _replaced(PostModel post) =>
      [for (final item in state.posts) item.id == post.id ? post : item];
}
