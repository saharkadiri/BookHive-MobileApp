import '../../../core/database/db_helper.dart';
import '../../../core/models/book_model.dart';
import '../../../core/models/library_entry_model.dart';
import '../../../core/models/return_result.dart';
import '../../../core/services/api_client.dart';

/// Repository managing reading shelves, progress tracking, and private notes.
class LibraryRepository {
  final DbHelper _db;
  final ApiClient _api;

  LibraryRepository(this._db, this._api);

  Future<List<LibraryEntryModel>> fetchLibrary() async {
    await _db.init();
    try {
      final res = await _api.getJson('/api/library');
      final remote = (res['entries'] as List<dynamic>)
          .map((e) => LibraryEntryModel.fromJson(e as Map<String, dynamic>))
          .toList();
      if (remote.isNotEmpty) {
        _db.libraryEntries
          ..clear()
          ..addAll(remote);
        await _db.persistAll();
      }
    } catch (_) {}
    return List.unmodifiable(_db.libraryEntries);
  }

  Future<ReturnResult<List<LibraryEntryModel>>> setBookStatus({
    required BookModel book,
    required ReadingStatus status,
  }) async {
    final idx = _db.libraryEntries.indexWhere((e) => e.book.id == book.id);
    final existing = idx != -1 ? _db.libraryEntries[idx] : null;
    final total = existing?.totalPages ?? book.pages;
    final entry = LibraryEntryModel(
      book: book,
      status: status,
      currentPage: status == ReadingStatus.finished
          ? total
          : (existing != null ? existing.currentPage.clamp(0, total) : 1),
      customTotalPages: existing?.customTotalPages,
      chapterLabel: status == ReadingStatus.reading
          ? (existing?.chapterLabel ?? 'Chapter 1')
          : existing?.chapterLabel,
      lastReadLabel: status == ReadingStatus.reading
          ? 'Updated today'
          : existing?.lastReadLabel,
      finishedDateLabel: status == ReadingStatus.finished
          ? (existing?.finishedDateLabel ?? 'Today')
          : existing?.finishedDateLabel,
      personalRating: book.userRating ?? existing?.personalRating ?? 5,
      notes: existing?.notes ?? const [],
    );
    if (idx != -1) {
      _db.libraryEntries[idx] = entry;
    } else {
      _db.libraryEntries.insert(0, entry);
    }
    await _db.persistAll();

    try {
      await _api.putJson('/api/library/${book.id}', {
        'status': status.name,
        'currentPage': entry.currentPage,
        'customTotalPages': entry.customTotalPages,
      });
    } catch (_) {
      await _db.enqueueMutation(
        type: 'library_status',
        bookId: book.id,
        payload: {'status': status.name, 'currentPage': entry.currentPage},
      );
    }
    return ReturnResult.ok(
      message: 'Added "${book.title}" to ${status.label}',
      data: List.unmodifiable(_db.libraryEntries),
    );
  }

  Future<ReturnResult<List<LibraryEntryModel>>> updateProgress({
    required String bookId,
    required int currentPage,
    int? customTotalPages,
  }) async {
    final idx = _db.libraryEntries.indexWhere((e) => e.book.id == bookId);
    if (idx == -1) return const ReturnResult.error('Book not in library.');

    final existing = _db.libraryEntries[idx];
    final total = customTotalPages ?? existing.totalPages;
    final clampedPage = currentPage.clamp(0, total);
    final isDone = clampedPage >= total && total > 0;
    final updated = existing.copyWith(
      currentPage: clampedPage,
      customTotalPages: customTotalPages,
      lastReadLabel: 'Updated just now',
      status: isDone ? ReadingStatus.finished : existing.status,
      finishedDateLabel: isDone ? 'Today' : existing.finishedDateLabel,
    );
    _db.libraryEntries[idx] = updated;
    await _db.persistAll();

    try {
      await _api.putJson('/api/library/$bookId', {
        'status': updated.status.name,
        'currentPage': clampedPage,
        'customTotalPages': total,
      });
    } catch (_) {
      await _db.enqueueMutation(
        type: 'library_status',
        bookId: bookId,
        payload: {
          'status': updated.status.name,
          'currentPage': clampedPage,
          'customTotalPages': total,
        },
      );
    }
    return ReturnResult.ok(
      message: 'Progress updated to page $clampedPage of $total!',
      data: List.unmodifiable(_db.libraryEntries),
    );
  }

  Future<ReturnResult<List<LibraryEntryModel>>> addNote({
    required String bookId,
    int? pageNumber,
    required String text,
  }) async {
    final idx = _db.libraryEntries.indexWhere((e) => e.book.id == bookId);
    if (idx == -1) return const ReturnResult.error('Book not in library.');
    final existing = _db.libraryEntries[idx];
    final note = ReadingNote(
      id: 'note_${DateTime.now().millisecondsSinceEpoch}',
      bookId: bookId,
      pageNumber: pageNumber,
      text: text.trim(),
      dateLabel: 'Just now',
    );
    _db.libraryEntries[idx] = existing.copyWith(
      notes: [note, ...existing.notes],
    );
    await _db.persistAll();

    try {
      await _api.postJson('/api/library/$bookId/notes', {
        'pageNumber': pageNumber,
        'text': text.trim(),
      });
    } catch (_) {}

    return ReturnResult.ok(
      message: 'Reading note saved.',
      data: List.unmodifiable(_db.libraryEntries),
    );
  }

  Future<ReturnResult<List<LibraryEntryModel>>> editNote({
    required String bookId,
    required String noteId,
    int? pageNumber,
    required String text,
  }) async {
    final idx = _db.libraryEntries.indexWhere((e) => e.book.id == bookId);
    if (idx == -1) return const ReturnResult.error('Book not in library.');
    final existing = _db.libraryEntries[idx];
    final nextNotes = existing.notes.map((n) {
      if (n.id != noteId) return n;
      return n.copyWith(
        pageNumber: pageNumber,
        clearPageNumber: pageNumber == null,
        text: text.trim(),
        dateLabel: 'Edited just now',
      );
    }).toList();
    _db.libraryEntries[idx] = existing.copyWith(notes: nextNotes);
    await _db.persistAll();

    try {
      await _api.putJson('/api/library/$bookId/notes/$noteId', {
        'pageNumber': pageNumber,
        'text': text.trim(),
      });
    } catch (_) {}

    return ReturnResult.ok(
      message: 'Reading note updated.',
      data: List.unmodifiable(_db.libraryEntries),
    );
  }

  Future<ReturnResult<List<LibraryEntryModel>>> deleteNote({
    required String bookId,
    required String noteId,
  }) async {
    final idx = _db.libraryEntries.indexWhere((e) => e.book.id == bookId);
    if (idx == -1) return const ReturnResult.error('Book not in library.');
    final existing = _db.libraryEntries[idx];
    final nextNotes = existing.notes.where((n) => n.id != noteId).toList();
    _db.libraryEntries[idx] = existing.copyWith(notes: nextNotes);
    await _db.persistAll();

    try {
      await _api.deleteJson('/api/library/$bookId/notes/$noteId');
    } catch (_) {}

    return ReturnResult.ok(
      message: 'Note deleted.',
      data: List.unmodifiable(_db.libraryEntries),
    );
  }

  Future<ReturnResult<List<LibraryEntryModel>>> removeBook(
    String bookId,
  ) async {
    _db.libraryEntries.removeWhere((e) => e.book.id == bookId);
    await _db.persistAll();
    try {
      await _api.deleteJson('/api/library/$bookId');
    } catch (_) {}
    return ReturnResult.ok(
      message: 'Removed book from library.',
      data: List.unmodifiable(_db.libraryEntries),
    );
  }
}
