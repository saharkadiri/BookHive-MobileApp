import 'package:equatable/equatable.dart';
import 'book_model.dart';

enum ReadingStatus {
  reading,
  finished,
  wantToRead,
}

/// Whether a book on the Reading shelf is moving, on hold or given up.
enum ReadingPace { active, paused, abandoned }

class ReadingNote extends Equatable {
  final String id;
  final String bookId;
  final int? pageNumber;
  final String text;
  final DateTime createdAt;
  final bool isPrivate;

  const ReadingNote({
    required this.id,
    required this.bookId,
    this.pageNumber,
    required this.text,
    required this.createdAt,
    this.isPrivate = true,
  });

  factory ReadingNote.fromRow(Map<String, dynamic> row) {
    return ReadingNote(
      id: row['id'] as String,
      bookId: row['book_id'] as String,
      pageNumber: (row['page_number'] as num?)?.toInt(),
      text: row['text'] as String? ?? '',
      createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
      isPrivate: !(row['is_shared'] as bool? ?? false),
    );
  }

  factory ReadingNote.fromJson(Map<String, dynamic> json) {
    return ReadingNote(
      id: json['id'] as String,
      bookId: json['bookId'] as String,
      pageNumber: (json['pageNumber'] as num?)?.toInt(),
      text: json['text'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      isPrivate: json['isPrivate'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'bookId': bookId,
        'pageNumber': pageNumber,
        'text': text,
        'createdAt': createdAt.toIso8601String(),
        'isPrivate': isPrivate,
      };

  ReadingNote copyWith({
    String? id,
    int? pageNumber,
    bool clearPageNumber = false,
    String? text,
    bool? isPrivate,
  }) {
    return ReadingNote(
      id: id ?? this.id,
      bookId: bookId,
      pageNumber: clearPageNumber ? null : (pageNumber ?? this.pageNumber),
      text: text ?? this.text,
      createdAt: createdAt,
      isPrivate: isPrivate ?? this.isPrivate,
    );
  }

  @override
  List<Object?> get props =>
      [id, bookId, pageNumber, text, createdAt, isPrivate];
}

class LibraryEntryModel extends Equatable {
  final BookModel book;
  final ReadingStatus status;
  final ReadingPace pace;
  final int currentPage;
  final int? customTotalPages;
  final DateTime? startedAt;
  final DateTime? updatedAt;
  final DateTime? completedAt;
  final int? personalRating;
  final List<ReadingNote> notes;

  const LibraryEntryModel({
    required this.book,
    required this.status,
    this.pace = ReadingPace.active,
    this.currentPage = 0,
    this.customTotalPages,
    this.startedAt,
    this.updatedAt,
    this.completedAt,
    this.personalRating,
    this.notes = const [],
  });

  int get totalPages => (customTotalPages != null && customTotalPages! > 0)
      ? customTotalPages!
      : book.pages;

  double get progress =>
      totalPages > 0 ? (currentPage / totalPages).clamp(0.0, 1.0) : 0.0;

  // Rounded down, as in the design: page 120 of 320 is 37%.
  int get progressPercent => (progress * 100).floor();

  /// Moves the book to [next] and keeps the dates and page consistent.
  LibraryEntryModel movedTo(
    ReadingStatus next, {
    ReadingPace nextPace = ReadingPace.active,
    DateTime? now,
  }) {
    final at = now ?? DateTime.now();
    final rereading =
        next == ReadingStatus.reading && status == ReadingStatus.finished;
    return LibraryEntryModel(
      book: book,
      status: next,
      pace: next == ReadingStatus.reading ? nextPace : ReadingPace.active,
      currentPage: switch (next) {
        ReadingStatus.finished => totalPages > 0 ? totalPages : currentPage,
        ReadingStatus.reading => rereading ? 0 : currentPage,
        ReadingStatus.wantToRead => 0,
      },
      customTotalPages: customTotalPages,
      startedAt: next == ReadingStatus.wantToRead
          ? null
          : (rereading ? at : startedAt ?? at),
      updatedAt: at,
      completedAt: next != ReadingStatus.finished
          ? null
          : (status == ReadingStatus.finished ? completedAt ?? at : at),
      personalRating: personalRating,
      notes: notes,
    );
  }

  LibraryEntryModel copyWith({
    BookModel? book,
    int? currentPage,
    int? customTotalPages,
    DateTime? updatedAt,
    int? personalRating,
    List<ReadingNote>? notes,
  }) {
    return LibraryEntryModel(
      book: book ?? this.book,
      status: status,
      pace: pace,
      currentPage: currentPage ?? this.currentPage,
      customTotalPages: customTotalPages ?? this.customTotalPages,
      startedAt: startedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt: completedAt,
      personalRating: personalRating ?? this.personalRating,
      notes: notes ?? this.notes,
    );
  }

  String get databaseStatus => switch ((status, pace)) {
        (ReadingStatus.finished, _) => 'completed',
        (ReadingStatus.wantToRead, _) => 'want_to_read',
        (ReadingStatus.reading, ReadingPace.active) => 'currently_reading',
        (ReadingStatus.reading, ReadingPace.paused) => 'paused',
        (ReadingStatus.reading, ReadingPace.abandoned) => 'abandoned',
      };

  static (ReadingStatus, ReadingPace) statusFromDatabase(String value) =>
      switch (value) {
        'completed' => (ReadingStatus.finished, ReadingPace.active),
        'currently_reading' => (ReadingStatus.reading, ReadingPace.active),
        'paused' => (ReadingStatus.reading, ReadingPace.paused),
        'abandoned' => (ReadingStatus.reading, ReadingPace.abandoned),
        _ => (ReadingStatus.wantToRead, ReadingPace.active),
      };

  /// Builds an entry from a `library_entries` row with its book and notes.
  factory LibraryEntryModel.fromRow(Map<String, dynamic> row) {
    final (status, pace) = statusFromDatabase(row['status'] as String);
    DateTime? date(String column) =>
        DateTime.tryParse(row[column] as String? ?? '')?.toLocal();
    return LibraryEntryModel(
      book: BookModel.fromRow(Map<String, dynamic>.from(row['books'] as Map)),
      status: status,
      pace: pace,
      currentPage: (row['current_page'] as num?)?.toInt() ?? 0,
      customTotalPages: (row['custom_total_pages'] as num?)?.toInt(),
      startedAt: date('started_at'),
      updatedAt: date('updated_at'),
      completedAt: date('completed_at'),
      personalRating: (row['personal_rating'] as num?)?.toInt(),
      notes: (row['reading_notes'] as List<dynamic>? ?? [])
          .map((note) =>
              ReadingNote.fromRow(Map<String, dynamic>.from(note as Map)))
          .toList(),
    );
  }

  factory LibraryEntryModel.fromJson(Map<String, dynamic> json) {
    DateTime? date(String key) => DateTime.tryParse(json[key] as String? ?? '');
    return LibraryEntryModel(
      book: BookModel.fromJson(json['book'] as Map<String, dynamic>),
      status: ReadingStatus.values.byName(json['status'] as String),
      pace: ReadingPace.values.asNameMap()[json['pace']] ?? ReadingPace.active,
      currentPage: (json['currentPage'] as num?)?.toInt() ?? 0,
      customTotalPages: (json['customTotalPages'] as num?)?.toInt(),
      startedAt: date('startedAt'),
      updatedAt: date('updatedAt'),
      completedAt: date('completedAt'),
      personalRating: (json['personalRating'] as num?)?.toInt(),
      notes: (json['notes'] as List<dynamic>? ?? [])
          .map((e) => ReadingNote.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'book': book.toJson(),
        'status': status.name,
        'pace': pace.name,
        'currentPage': currentPage,
        'customTotalPages': customTotalPages,
        'startedAt': startedAt?.toIso8601String(),
        'updatedAt': updatedAt?.toIso8601String(),
        'completedAt': completedAt?.toIso8601String(),
        'personalRating': personalRating,
        'notes': notes.map((n) => n.toJson()).toList(),
      };

  @override
  List<Object?> get props => [
        book,
        status,
        pace,
        currentPage,
        customTotalPages,
        startedAt,
        updatedAt,
        completedAt,
        personalRating,
        notes,
      ];
}
