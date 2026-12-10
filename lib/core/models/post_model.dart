import 'package:equatable/equatable.dart';

class PostComment extends Equatable {
  final String id;
  final String authorName;
  final String authorInitials;
  final String text;
  final String timeAgo;
  const PostComment({
    required this.id,
    required this.authorName,
    required this.authorInitials,
    required this.text,
    required this.timeAgo,
  });

  factory PostComment.fromJson(Map<String, dynamic> json) {
    return PostComment(
      id: json['id'] as String? ?? '',
      authorName: json['authorName'] as String? ?? '',
      authorInitials: json['authorInitials'] as String? ?? 'BH',
      text: json['text'] as String? ?? '',
      timeAgo: json['timeAgo'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'authorName': authorName,
        'authorInitials': authorInitials,
        'text': text,
        'timeAgo': timeAgo,
      };

  @override
  List<Object?> get props => [id, authorName, text, timeAgo];
}

class PostModel extends Equatable {
  final String id;
  final String authorId;
  final String authorName;
  final String authorInitials;
  final String timeAgo;
  final String text;
  final String? taggedBookId;
  final String? taggedBookTitle;
  final bool hasPhotoPlaceholder;
  final String? photoCaption;
  final bool isSpoiler;
  final int likesCount;
  final bool isLiked;
  final List<PostComment> comments;

  const PostModel({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorInitials,
    required this.timeAgo,
    required this.text,
    this.taggedBookId,
    this.taggedBookTitle,
    this.hasPhotoPlaceholder = false,
    this.photoCaption,
    this.isSpoiler = false,
    this.likesCount = 0,
    this.isLiked = false,
    this.comments = const [],
  });

  PostModel copyWith({
    String? text,
    int? likesCount,
    bool? isLiked,
    List<PostComment>? comments,
  }) {
    return PostModel(
      id: id,
      authorId: authorId,
      authorName: authorName,
      authorInitials: authorInitials,
      timeAgo: timeAgo,
      text: text ?? this.text,
      taggedBookId: taggedBookId,
      taggedBookTitle: taggedBookTitle,
      hasPhotoPlaceholder: hasPhotoPlaceholder,
      photoCaption: photoCaption,
      isSpoiler: isSpoiler,
      likesCount: likesCount ?? this.likesCount,
      isLiked: isLiked ?? this.isLiked,
      comments: comments ?? this.comments,
    );
  }

  factory PostModel.fromJson(Map<String, dynamic> json) {
    return PostModel(
      id: json['id'] as String,
      authorId: json['authorId'] as String? ?? '',
      authorName: json['authorName'] as String? ?? '',
      authorInitials: json['authorInitials'] as String? ?? 'BH',
      timeAgo: json['timeAgo'] as String? ?? '',
      text: json['text'] as String? ?? '',
      taggedBookId: json['taggedBookId'] as String?,
      taggedBookTitle: json['taggedBookTitle'] as String?,
      hasPhotoPlaceholder: json['hasPhotoPlaceholder'] as bool? ?? false,
      photoCaption: json['photoCaption'] as String?,
      isSpoiler: json['isSpoiler'] as bool? ?? false,
      likesCount: (json['likesCount'] as num?)?.toInt() ?? 0,
      isLiked: json['isLiked'] as bool? ?? false,
      comments: (json['comments'] as List<dynamic>? ?? [])
          .map((e) => PostComment.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'authorId': authorId,
        'authorName': authorName,
        'authorInitials': authorInitials,
        'timeAgo': timeAgo,
        'text': text,
        'taggedBookId': taggedBookId,
        'taggedBookTitle': taggedBookTitle,
        'hasPhotoPlaceholder': hasPhotoPlaceholder,
        'photoCaption': photoCaption,
        'isSpoiler': isSpoiler,
        'likesCount': likesCount,
        'isLiked': isLiked,
        'comments': comments.map((c) => c.toJson()).toList(),
      };

  @override
  List<Object?> get props => [
        id,
        authorId,
        text,
        likesCount,
        isLiked,
        comments,
        isSpoiler,
      ];
}
