import 'package:equatable/equatable.dart';

class PostComment extends Equatable {
  final String id;
  final String authorId;
  final String authorName;
  final String authorInitials;
  final String text;
  final String timeAgo;

  const PostComment({
    required this.id,
    this.authorId = '',
    required this.authorName,
    required this.authorInitials,
    required this.text,
    required this.timeAgo,
  });

  @override
  List<Object?> get props => [id, authorId, authorName, text, timeAgo];
}

class PostModel extends Equatable {
  final String id;
  final String authorId;
  final String authorName;
  final String authorInitials;
  final String? authorAvatarUrl;
  final String timeAgo;
  final String text;
  final String? taggedBookId;
  final String? taggedBookTitle;
  final String? photoUrl;
  final bool isSpoiler;
  final int likesCount;
  final bool isLiked;
  final List<PostComment> comments;

  const PostModel({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorInitials,
    this.authorAvatarUrl,
    required this.timeAgo,
    required this.text,
    this.taggedBookId,
    this.taggedBookTitle,
    this.photoUrl,
    this.isSpoiler = false,
    this.likesCount = 0,
    this.isLiked = false,
    this.comments = const [],
  });

  PostModel copyWith({
    int? likesCount,
    bool? isLiked,
    List<PostComment>? comments,
  }) {
    return PostModel(
      id: id,
      authorId: authorId,
      authorName: authorName,
      authorInitials: authorInitials,
      authorAvatarUrl: authorAvatarUrl,
      timeAgo: timeAgo,
      text: text,
      taggedBookId: taggedBookId,
      taggedBookTitle: taggedBookTitle,
      photoUrl: photoUrl,
      isSpoiler: isSpoiler,
      likesCount: likesCount ?? this.likesCount,
      isLiked: isLiked ?? this.isLiked,
      comments: comments ?? this.comments,
    );
  }

  @override
  List<Object?> get props => [
        id,
        authorId,
        text,
        likesCount,
        isLiked,
        comments,
        isSpoiler,
        taggedBookId,
        photoUrl,
      ];
}
