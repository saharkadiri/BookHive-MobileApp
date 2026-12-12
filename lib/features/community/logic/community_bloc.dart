import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/bloc/async_status.dart';
import '../../../core/models/post_model.dart';
import '../../../core/models/return_result.dart';
import '../../../core/models/user_model.dart';
import '../data/community_repository.dart';

sealed class CommunityEvent extends Equatable {
  const CommunityEvent();
  @override
  List<Object?> get props => [];
}

final class CommunityLoadRequested extends CommunityEvent {
  const CommunityLoadRequested();
}

final class CommunityPostCreated extends CommunityEvent {
  final UserModel author;
  final String text;
  final String? taggedBookId;
  final String? taggedBookTitle;
  final Uint8List? photoBytes;
  final String? photoExtension;
  final String? photoContentType;
  final bool isSpoiler;

  const CommunityPostCreated({
    required this.author,
    required this.text,
    this.taggedBookId,
    this.taggedBookTitle,
    this.photoBytes,
    this.photoExtension,
    this.photoContentType,
    this.isSpoiler = false,
  });

  @override
  List<Object?> get props =>
      [author, text, taggedBookId, photoBytes, isSpoiler];
}

final class CommunityPostEdited extends CommunityEvent {
  final String postId;
  final String text;
  final String? taggedBookId;
  final String? taggedBookTitle;
  final Uint8List? photoBytes;
  final String? photoExtension;
  final String? photoContentType;
  final bool removePhoto;
  final bool isSpoiler;

  const CommunityPostEdited({
    required this.postId,
    required this.text,
    this.taggedBookId,
    this.taggedBookTitle,
    this.photoBytes,
    this.photoExtension,
    this.photoContentType,
    this.removePhoto = false,
    this.isSpoiler = false,
  });

  @override
  List<Object?> get props =>
      [postId, text, taggedBookId, photoBytes, removePhoto, isSpoiler];
}

final class CommunityPostDeleted extends CommunityEvent {
  final String postId;
  const CommunityPostDeleted(this.postId);
  @override
  List<Object?> get props => [postId];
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
  final UserModel author;
  final String text;

  const CommunityCommentAdded({
    required this.postId,
    required this.author,
    required this.text,
  });

  @override
  List<Object?> get props => [postId, author, text];
}

class CommunityState extends Equatable {
  final AsyncStatus status;
  final List<PostModel> posts;
  final Set<String> hiddenPostIds;
  final Set<String> reportedPostIds;
  final String? errorMessage;
  final ReturnResult<dynamic>? lastResult;

  const CommunityState({
    this.status = AsyncStatus.initial,
    this.posts = const [],
    this.hiddenPostIds = const {},
    this.reportedPostIds = const {},
    this.errorMessage,
    this.lastResult,
  });

  List<PostModel> get visiblePosts =>
      posts.where((p) => !hiddenPostIds.contains(p.id)).toList();

  List<PostModel> postsByUser(String userId) =>
      posts.where((p) => p.authorId == userId).toList();

  CommunityState copyWith({
    AsyncStatus? status,
    List<PostModel>? posts,
    Set<String>? hiddenPostIds,
    Set<String>? reportedPostIds,
    String? errorMessage,
    ReturnResult<dynamic>? lastResult,
  }) {
    return CommunityState(
      status: status ?? this.status,
      posts: posts ?? this.posts,
      hiddenPostIds: hiddenPostIds ?? this.hiddenPostIds,
      reportedPostIds: reportedPostIds ?? this.reportedPostIds,
      errorMessage: errorMessage,
      lastResult: lastResult,
    );
  }

  @override
  List<Object?> get props => [
        status,
        posts,
        hiddenPostIds,
        reportedPostIds,
        errorMessage,
        lastResult,
      ];
}

class CommunityBloc extends Bloc<CommunityEvent, CommunityState> {
  final CommunityRepository _communityRepository;

  CommunityBloc(this._communityRepository) : super(const CommunityState()) {
    on<CommunityLoadRequested>(_onLoad);
    on<CommunityPostCreated>(_onCreatePost);
    on<CommunityPostEdited>(_onEditPost);
    on<CommunityPostDeleted>(_onDeletePost);
    on<CommunityPostHidden>(_onHidePost);
    on<CommunityPostUnhidden>(_onUnhidePost);
    on<CommunityPostReported>(_onReportPost);
    on<CommunityPostLikeToggled>(_onToggleLike);
    on<CommunityCommentAdded>(_onAddComment);
  }

  Future<void> _onLoad(
    CommunityLoadRequested event,
    Emitter<CommunityState> emit,
  ) async {
    // Do not leave one account's like state on screen while another account's
    // feed is loading (or if the new account is offline).
    emit(state.copyWith(status: AsyncStatus.loading, posts: const []));
    try {
      final posts = await _communityRepository.fetchPosts();
      emit(state.copyWith(status: AsyncStatus.success, posts: posts));
    } catch (e) {
      emit(state.copyWith(
        status: AsyncStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onCreatePost(
    CommunityPostCreated event,
    Emitter<CommunityState> emit,
  ) async {
    emit(state.copyWith(status: AsyncStatus.loading));
    final res = await _communityRepository.createPost(
      author: event.author,
      text: event.text,
      taggedBookId: event.taggedBookId,
      taggedBookTitle: event.taggedBookTitle,
      photoBytes: event.photoBytes,
      photoExtension: event.photoExtension,
      photoContentType: event.photoContentType,
      isSpoiler: event.isSpoiler,
    );
    if (res.success && res.data != null) {
      emit(state.copyWith(
        status: AsyncStatus.success,
        posts: [res.data!, ...state.posts.where((p) => p.id != res.data!.id)],
        lastResult: res,
      ));
    } else {
      emit(state.copyWith(
        status: AsyncStatus.failure,
        errorMessage: res.message,
        lastResult: res,
      ));
    }
  }

  Future<void> _onEditPost(
    CommunityPostEdited event,
    Emitter<CommunityState> emit,
  ) async {
    emit(state.copyWith(status: AsyncStatus.loading));
    final res = await _communityRepository.editPost(
      postId: event.postId,
      text: event.text,
      taggedBookId: event.taggedBookId,
      taggedBookTitle: event.taggedBookTitle,
      photoBytes: event.photoBytes,
      photoExtension: event.photoExtension,
      photoContentType: event.photoContentType,
      removePhoto: event.removePhoto,
      isSpoiler: event.isSpoiler,
    );
    if (res.success && res.data != null) {
      final updated = res.data!;
      final next =
          state.posts.map((p) => p.id == updated.id ? updated : p).toList();
      emit(state.copyWith(
        status: AsyncStatus.success,
        posts: next,
        lastResult: res,
      ));
    } else {
      emit(state.copyWith(
        status: AsyncStatus.failure,
        errorMessage: res.message,
        lastResult: res,
      ));
    }
  }

  Future<void> _onDeletePost(
    CommunityPostDeleted event,
    Emitter<CommunityState> emit,
  ) async {
    emit(state.copyWith(status: AsyncStatus.loading));
    final res = await _communityRepository.deletePost(event.postId);
    if (res.success) {
      final next = state.posts.where((p) => p.id != event.postId).toList();
      emit(state.copyWith(
        status: AsyncStatus.success,
        posts: next,
        lastResult: res,
      ));
    } else {
      emit(state.copyWith(
        status: AsyncStatus.failure,
        errorMessage: res.message,
        lastResult: res,
      ));
    }
  }

  void _onHidePost(CommunityPostHidden event, Emitter<CommunityState> emit) {
    final nextHidden = {...state.hiddenPostIds, event.postId};
    emit(state.copyWith(hiddenPostIds: nextHidden));
  }

  void _onUnhidePost(
    CommunityPostUnhidden event,
    Emitter<CommunityState> emit,
  ) {
    final nextHidden = {...state.hiddenPostIds}..remove(event.postId);
    emit(state.copyWith(hiddenPostIds: nextHidden));
  }

  void _onReportPost(
    CommunityPostReported event,
    Emitter<CommunityState> emit,
  ) {
    final nextReported = {...state.reportedPostIds, event.postId};
    final nextHidden = {...state.hiddenPostIds, event.postId};
    emit(state.copyWith(
      reportedPostIds: nextReported,
      hiddenPostIds: nextHidden,
    ));
  }

  Future<void> _onToggleLike(
    CommunityPostLikeToggled event,
    Emitter<CommunityState> emit,
  ) async {
    emit(state.copyWith(status: AsyncStatus.loading));
    final res = await _communityRepository.toggleLike(event.postId);
    if (res.success && res.data != null) {
      final next =
          state.posts.map((p) => p.id == res.data!.id ? res.data! : p).toList();
      emit(state.copyWith(
        status: AsyncStatus.success,
        posts: next,
        lastResult: res,
      ));
    } else {
      emit(state.copyWith(
        status: AsyncStatus.failure,
        errorMessage: res.message,
        lastResult: res,
      ));
    }
  }

  Future<void> _onAddComment(
    CommunityCommentAdded event,
    Emitter<CommunityState> emit,
  ) async {
    emit(state.copyWith(status: AsyncStatus.loading));
    final res = await _communityRepository.addPostComment(
      postId: event.postId,
      author: event.author,
      text: event.text,
    );
    if (res.success && res.data != null) {
      final next =
          state.posts.map((p) => p.id == res.data!.id ? res.data! : p).toList();
      emit(state.copyWith(
        status: AsyncStatus.success,
        posts: next,
        lastResult: res,
      ));
    } else {
      emit(state.copyWith(
        status: AsyncStatus.failure,
        errorMessage: res.message,
        lastResult: res,
      ));
    }
  }
}
