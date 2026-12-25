import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/database/db_helper.dart';
import '../../../core/models/book_model.dart';
import '../../../core/models/library_entry_model.dart';
import '../../../core/models/return_result.dart';
import '../../../core/utils/network_errors.dart';

typedef LibraryResult = ReturnResult<List<LibraryEntryModel>>;

class LibraryRepository {
  static const _offlineMessage =
      'Saved on this device. It will sync when you are online.';
  static LibraryResult get _notInLibrary =>
      LibraryResult.error('Book not in library.');
  static LibraryResult get _signIn =>
      LibraryResult.error('Sign in to update your library.');

  final DbHelper _db;
  final SupabaseClient _supabase;

  LibraryRepository(this._db, this._supabase);

  Future<List<LibraryEntryModel>> fetchLibrary() async {
    await _db.init();
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return const [];
    if (_db.libraryCacheOwnerId != userId) {
      _db.libraryEntries.clear();
      _db.libraryCacheOwnerId = userId;
      await _db.persistAll();
    }
    try {
      final rows = await _supabase
          .from('library_entries')
          .select('*, books(*), reading_notes(*)')
          .eq('user_id', userId)
          .order('updated_at', ascending: false);
      final entries = rows
          // A book hidden by moderation comes back without its details.
          .where((row) => row['books'] != null)
          .map(LibraryEntryModel.fromRow)
          .toList();
      _db.libraryEntries
        ..clear()
        ..addAll(entries);
      await _db.persistAll();
      return List.unmodifiable(entries);
    } catch (error) {
      if (isOfflineError(error) && _db.libraryEntries.isNotEmpty) {
        return List.unmodifiable(_db.libraryEntries);
      }
      rethrow;
    }
  }

  Future<LibraryResult> setBookStatus({
    required BookModel book,
    required ReadingStatus status,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return _signIn;
    final current = _entry(book.id) ??
        LibraryEntryModel(
          book: book,
          status: ReadingStatus.wantToRead,
          personalRating: book.userRating,
        );
    return _saveEntry(
      userId,
      current.movedTo(status),
      message: 'Library updated.',
    );
  }

  /// Reaching the last page finishes the book. Any other page makes a paused
  /// or abandoned book active again.
  Future<LibraryResult> updateProgress({
    required String bookId,
    required int currentPage,
    int? customTotalPages,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return _signIn;
    final entry = _entry(bookId);
    if (entry == null) return _notInLibrary;
    final total = customTotalPages ?? entry.totalPages;
    if (total <= 0) {
      return ReturnResult.error('Total pages must be greater than zero.');
    }
    final page = currentPage.clamp(0, total);
    var updated = entry.copyWith(
      currentPage: page,
      customTotalPages: total == entry.book.pages ? null : total,
      updatedAt: DateTime.now(),
    );
    if (page >= total) {
      updated = updated.movedTo(ReadingStatus.finished);
    } else if (entry.status == ReadingStatus.wantToRead ||
        entry.pace != ReadingPace.active) {
      updated = updated.movedTo(ReadingStatus.reading);
    }
    return _saveEntry(
      userId,
      updated,
      message: 'Progress updated to page $page of $total.',
    );
  }

  Future<LibraryResult> removeBook(String bookId) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return _signIn;
    if (_entry(bookId) == null) return _notInLibrary;
    return _write(
      userId: userId,
      type: 'library_entry_delete',
      bookId: bookId,
      payload: {'user_id': userId, 'book_id': bookId},
      message: 'Removed book from library.',
      remote: () => _supabase
          .from('library_entries')
          .delete()
          .eq('user_id', userId)
          .eq('book_id', bookId),
      local: () =>
          _db.libraryEntries.removeWhere((entry) => entry.book.id == bookId),
    );
  }

  Future<LibraryResult> addNote({
    required String bookId,
    int? pageNumber,
    required String text,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return _signIn;
    final entry = _entry(bookId);
    if (entry == null) return _notInLibrary;
    if (text.trim().isEmpty) {
      return ReturnResult.error('A note cannot be empty.');
    }
    var note = ReadingNote(
      id: 'local_${DateTime.now().microsecondsSinceEpoch}',
      bookId: bookId,
      pageNumber: pageNumber,
      text: text.trim(),
      createdAt: DateTime.now(),
    );
    final row = {
      'user_id': userId,
      'book_id': bookId,
      'page_number': pageNumber,
      'text': note.text,
    };
    return _write(
      userId: userId,
      type: 'reading_note_insert',
      bookId: bookId,
      payload: {...row, 'local_note_id': note.id},
      message: 'Reading note saved.',
      remote: () async {
        note = ReadingNote.fromRow(
          await _supabase.from('reading_notes').insert(row).select().single(),
        );
      },
      local: () => _replaceNotes(bookId, (notes) => [note, ...notes]),
    );
  }

  Future<LibraryResult> editNote({
    required String bookId,
    required String noteId,
    int? pageNumber,
    required String text,
  }) async {
    if (text.trim().isEmpty) {
      return ReturnResult.error('A note cannot be empty.');
    }
    return _changeNote(
      bookId: bookId,
      noteId: noteId,
      message: 'Reading note updated.',
      values: {'page_number': pageNumber, 'text': text.trim()},
      change: (note) => note.copyWith(
        pageNumber: pageNumber,
        clearPageNumber: pageNumber == null,
        text: text.trim(),
      ),
    );
  }

  /// Shows the note on the book's page, or makes it private again.
  Future<LibraryResult> setNoteShared({
    required String bookId,
    required String noteId,
    required bool isShared,
  }) =>
      _changeNote(
        bookId: bookId,
        noteId: noteId,
        message: isShared
            ? 'Note shared on the book page.'
            : 'Note is private again.',
        values: {'is_shared': isShared},
        change: (note) => note.copyWith(isPrivate: !isShared),
      );

  Future<LibraryResult> deleteNote({
    required String bookId,
    required String noteId,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return _signIn;
    return _write(
      userId: userId,
      type: 'reading_note_delete',
      bookId: bookId,
      payload: {'id': noteId},
      message: 'Note deleted.',
      remote: _isLocal(noteId)
          ? null
          : () => _supabase.from('reading_notes').delete().eq('id', noteId),
      local: () => _replaceNotes(
        bookId,
        (notes) => notes.where((note) => note.id != noteId).toList(),
      ),
    );
  }

  Future<LibraryResult> _changeNote({
    required String bookId,
    required String noteId,
    required String message,
    required Map<String, dynamic> values,
    required ReadingNote Function(ReadingNote note) change,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return _signIn;
    final entry = _entry(bookId);
    if (entry == null) return _notInLibrary;
    if (!entry.notes.any((note) => note.id == noteId)) {
      return ReturnResult.error('Note not found.');
    }
    return _write(
      userId: userId,
      type: 'reading_note_update',
      bookId: bookId,
      payload: {'id': noteId, ...values},
      message: message,
      remote: _isLocal(noteId)
          ? null
          : () =>
              _supabase.from('reading_notes').update(values).eq('id', noteId),
      local: () => _replaceNotes(
        bookId,
        (notes) => [
          for (final note in notes) note.id == noteId ? change(note) : note,
        ],
      ),
    );
  }

  Future<LibraryResult> _saveEntry(
    String userId,
    LibraryEntryModel entry, {
    required String message,
  }) {
    final payload = {
      'user_id': userId,
      'book_id': entry.book.id,
      'status': entry.databaseStatus,
      'current_page': entry.currentPage,
      'custom_total_pages': entry.customTotalPages,
      'personal_rating': entry.personalRating,
      'started_at': entry.startedAt?.toUtc().toIso8601String(),
      'completed_at': entry.completedAt?.toUtc().toIso8601String(),
    };
    return _write(
      userId: userId,
      type: 'library_entry_upsert',
      bookId: entry.book.id,
      payload: payload,
      message: message,
      remote: () => _supabase
          .from('library_entries')
          .upsert(payload, onConflict: 'user_id,book_id'),
      local: () {
        _db.libraryEntries
          ..removeWhere((item) => item.book.id == entry.book.id)
          ..insert(0, entry);
        _db.libraryCacheOwnerId = userId;
      },
    );
  }

  /// Sends a change, or queues it when offline, then updates the local copy.
  /// A null [remote] means the row itself is still waiting to be sent.
  Future<LibraryResult> _write({
    required String userId,
    required String type,
    required String bookId,
    required Map<String, dynamic> payload,
    required String message,
    required Future<void> Function()? remote,
    required void Function() local,
  }) async {
    var result = message;
    try {
      if (remote == null) {
        await _queue(type, userId, bookId, payload);
        result = _offlineMessage;
      } else {
        await remote();
      }
    } on Exception catch (error) {
      if (!isOfflineError(error)) {
        return ReturnResult.error(errorMessage(error));
      }
      await _queue(type, userId, bookId, payload);
      result = _offlineMessage;
    }
    local();
    await _db.persistAll();
    return ReturnResult.ok(
      message: result,
      data: List.unmodifiable(_db.libraryEntries),
    );
  }

  Future<void> _queue(
    String type,
    String userId,
    String bookId,
    Map<String, dynamic> payload,
  ) =>
      _db.enqueueMutation(
        type: type,
        ownerId: userId,
        bookId: bookId,
        payload: payload,
      );

  LibraryEntryModel? _entry(String bookId) {
    for (final entry in _db.libraryEntries) {
      if (entry.book.id == bookId) return entry;
    }
    return null;
  }

  void _replaceNotes(
    String bookId,
    List<ReadingNote> Function(List<ReadingNote> notes) change,
  ) {
    final index =
        _db.libraryEntries.indexWhere((entry) => entry.book.id == bookId);
    if (index == -1) return;
    final entry = _db.libraryEntries[index];
    _db.libraryEntries[index] = entry.copyWith(notes: change(entry.notes));
  }

  static bool _isLocal(String noteId) => noteId.startsWith('local_');
}
