import 'package:equatable/equatable.dart';
import 'book_model.dart';

enum ReadingStatus {
  reading,
  finished,
  wantToRead,
}

extension ReadingStatusX on ReadingStatus {
  String get label {
    switch (this) {
      case ReadingStatus.reading:
        return 'I am reading';
      case ReadingStatus.finished:
        return 'I read';
      case ReadingStatus.wantToRead:
        return 'Want to read';
    }
  }

  String get shelfTitle {
    switch (this) {
      case ReadingStatus.reading:
        return 'Currently Reading';
      case ReadingStatus.finished:
        return 'Finished Reading';
      case ReadingStatus.wantToRead:
        return 'Want to Read';
    }
  }
}

class ReadingNote extends Equatable {
  final String id;
  final String bookId;
  final int? pageNumber;
  final String text;
  final String dateLabel;
  final bool isPrivate;

  const ReadingNote({
    required this.id,
    required this.bookId,
    this.pageNumber,
    required this.text,
    required this.dateLabel,
    this.isPrivate = true,
  });

  factory ReadingNote.fromJson(Map<String, dynamic> json) {
    return ReadingNote(
      id: json['id'] as String,
      bookId: json['bookId'] as String,
      pageNumber: (json['pageNumber'] as num?)?.toInt(),
      text: json['text'] as String? ?? '',
      dateLabel: json['dateLabel'] as String? ?? '',
      isPrivate: json['isPrivate'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'bookId': bookId,
        'pageNumber': pageNumber,
        'text': text,
        'dateLabel': dateLabel,
        'isPrivate': isPrivate,
      };

  ReadingNote copyWith({
    int? pageNumber,
    bool clearPageNumber = false,
    String? text,
    String? dateLabel,
    bool? isPrivate,
  }) {
    return ReadingNote(
      id: id,
      bookId: bookId,
      pageNumber: clearPageNumber ? null : (pageNumber ?? this.pageNumber),
      text: text ?? this.text,
      dateLabel: dateLabel ?? this.dateLabel,
      isPrivate: isPrivate ?? this.isPrivate,
    );
  }

  @override
  List<Object?> get props => [id, bookId, pageNumber, text, dateLabel, isPrivate];
}

class LibraryEntryModel extends Equatable {
  final BookModel book;
  final ReadingStatus status;
  final int currentPage;
  final int? customTotalPages;
  final String? chapterLabel;
  final String? lastReadLabel;
  final String? finishedDateLabel;
  final int? personalRating;
  final List<ReadingNote> notes;

  const LibraryEntryModel({
    required this.book,
    required this.status,
    this.currentPage = 0,
    this.customTotalPages,
    this.chapterLabel,
    this.lastReadLabel,
    this.finishedDateLabel,
    this.personalRating,
    this.notes = const [],
  });

  int get totalPages =>
      (customTotalPages != null && customTotalPages! > 0)
          ? customTotalPages!
          : book.pages;

  double get progress =>
      totalPages > 0 ? (currentPage / totalPages).clamp(0.0, 1.0) : 0.0;

  int get progressPercent => (progress * 100).round();

  LibraryEntryModel copyWith({
    BookModel? book,
    ReadingStatus? status,
    int? currentPage,
    int? customTotalPages,
    String? chapterLabel,
    String? lastReadLabel,
    String? finishedDateLabel,
    int? personalRating,
    List<ReadingNote>? notes,
  }) {
    return LibraryEntryModel(
      book: book ?? this.book,
      status: status ?? this.status,
      currentPage: currentPage ?? this.currentPage,
      customTotalPages: customTotalPages ?? this.customTotalPages,
      chapterLabel: chapterLabel ?? this.chapterLabel,
      lastReadLabel: lastReadLabel ?? this.lastReadLabel,
      finishedDateLabel: finishedDateLabel ?? this.finishedDateLabel,
      personalRating: personalRating ?? this.personalRating,
      notes: notes ?? this.notes,
    );
  }
  factory LibraryEntryModel.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status'] as String? ?? 'wantToRead';
    final status = ReadingStatus.values.firstWhere(
      (s) => s.name == rawStatus,
      orElse: () => ReadingStatus.wantToRead,
    );
    return LibraryEntryModel(
      book: BookModel.fromJson(json['book'] as Map<String, dynamic>),
      status: status,
      currentPage: (json['currentPage'] as num?)?.toInt() ?? 0,
      customTotalPages: (json['customTotalPages'] as num?)?.toInt(),
      chapterLabel: json['chapterLabel'] as String?,
      lastReadLabel: json['lastReadLabel'] as String?,
      finishedDateLabel: json['finishedDateLabel'] as String?,
      personalRating: (json['personalRating'] as num?)?.toInt(),
      notes: (json['notes'] as List<dynamic>? ?? [])
          .map((e) => ReadingNote.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'book': book.toJson(),
        'status': status.name,
        'currentPage': currentPage,
        'customTotalPages': customTotalPages,
        'chapterLabel': chapterLabel,
        'lastReadLabel': lastReadLabel,
        'finishedDateLabel': finishedDateLabel,
        'personalRating': personalRating,
        'notes': notes.map((n) => n.toJson()).toList(),
      };

  @override
  List<Object?> get props => [
        book,
        status,
        currentPage,
        customTotalPages,
        chapterLabel,
        lastReadLabel,
        finishedDateLabel,
        personalRating,
        notes,
      ];
}
