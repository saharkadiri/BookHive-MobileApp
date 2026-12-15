import 'dart:async';
import 'package:http/http.dart' show ClientException;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/database/db_helper.dart';
import '../../../core/models/book_model.dart';
import '../../../core/models/library_entry_model.dart';
import '../../../core/models/return_result.dart';

class LibraryRepository {
  final DbHelper _db;
  final SupabaseClient _supabase;

  LibraryRepository(this._db, this._supabase);

  Future<List<LibraryEntryModel>> fetchLibrary() async {
    await _db.init();
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return const [];
    }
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
      final entries = rows.map((row) {
        final bookRow = Map<String, dynamic>.from(row['books'] as Map);
        final book = _bookFromRow(bookRow);
        final notes = (row['reading_notes'] as List<dynamic>? ?? [])
            .map((item) => _noteFromRow(Map<String, dynamic>.from(item as Map)))
            .toList();
        return LibraryEntryModel(
          book: book,
          status: _readingStatus(row['status'] as String),
          currentPage: (row['current_page'] as num?)?.toInt() ?? 0,
          customTotalPages: (row['custom_total_pages'] as num?)?.toInt(),
          lastReadLabel: _dateLabel(row['updated_at'] as String?),
          finishedDateLabel: _dateLabel(row['completed_at'] as String?),
          personalRating: (row['personal_rating'] as num?)?.toInt(),
          notes: notes,
        );
      }).toList();
      _db.libraryEntries
        ..clear()
        ..addAll(entries);
      _db.libraryCacheOwnerId = userId;
      await _db.persistAll();
      return List.unmodifiable(entries);
    } on Exception catch (error) {
      if (error is! ClientException && error is! TimeoutException) rethrow;
      if (_db.libraryCacheOwnerId == userId && _db.libraryEntries.isNotEmpty) {
        return List.unmodifiable(_db.libraryEntries);
      }
      rethrow;
    }
  }

  Future<ReturnResult<List<LibraryEntryModel>>> setBookStatus({
    required BookModel book,
    required ReadingStatus status,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return const ReturnResult.error('Sign in to update your library.');
    }
    final idx = _db.libraryEntries.indexWhere((e) => e.book.id == book.id);
    final existing = idx == -1 ? null : _db.libraryEntries[idx];
    final total = existing?.totalPages ?? book.pages;
    final entry = LibraryEntryModel(
      book: book,
      status: status,
      currentPage: status == ReadingStatus.finished
          ? total
          : status == ReadingStatus.reading &&
                  existing?.status == ReadingStatus.finished
              ? 0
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
      personalRating: book.userRating ?? existing?.personalRating,
      notes: existing?.notes ?? const [],
    );
    final payload = _entryPayload(userId, entry);
    try {
      await _supabase
          .from('library_entries')
          .upsert(payload, onConflict: 'user_id,book_id');
      await _saveEntry(entry);
      return ReturnResult.ok(
        message: 'Added "${book.title}" to ${status.label}',
        data: List.unmodifiable(_db.libraryEntries),
      );
    } on PostgrestException catch (error) {
      return ReturnResult.error(error.message);
    } on Exception catch (error) {
      if (error is AuthException) return ReturnResult.error(error.message);
      if (error is! ClientException && error is! TimeoutException) rethrow;
      await _db.enqueueMutation(
        type: 'library_entry_upsert',
        bookId: book.id,
        payload: payload,
      );
      await _saveEntry(entry);
      return ReturnResult.ok(
        message: 'Library change saved on this device. Sync will retry: $error',
        data: List.unmodifiable(_db.libraryEntries),
      );
    }
  }

  Future<ReturnResult<List<LibraryEntryModel>>> updateProgress({
    required String bookId,
    required int currentPage,
    int? customTotalPages,
  }) async {
    final idx = _db.libraryEntries.indexWhere((e) => e.book.id == bookId);
    if (idx == -1) return const ReturnResult.error('Book not in library.');
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return const ReturnResult.error('Sign in to update reading progress.');
    }
    final existing = _db.libraryEntries[idx];
    final total = customTotalPages ?? existing.totalPages;
    if (total <= 0) {
      return const ReturnResult.error('Total pages must be greater than zero.');
    }
    final clampedPage = currentPage.clamp(0, total);
    final isDone = clampedPage >= total;
    final updated = existing.copyWith(
      currentPage: clampedPage,
      customTotalPages: customTotalPages,
      lastReadLabel: 'Updated just now',
      status: isDone ? ReadingStatus.finished : existing.status,
      finishedDateLabel: isDone ? 'Today' : existing.finishedDateLabel,
    );
    final payload = _entryPayload(userId, updated);
    try {
      await _supabase
          .from('library_entries')
          .upsert(payload, onConflict: 'user_id,book_id');
      await _saveEntry(updated);
      return ReturnResult.ok(
        message: 'Progress updated to page $clampedPage of $total!',
        data: List.unmodifiable(_db.libraryEntries),
      );
    } on PostgrestException catch (error) {
      return ReturnResult.error(error.message);
    } on Exception catch (error) {
      if (error is AuthException) return ReturnResult.error(error.message);
      if (error is! ClientException && error is! TimeoutException) rethrow;
      await _db.enqueueMutation(
        type: 'library_entry_upsert',
        bookId: bookId,
        payload: payload,
      );
      await _saveEntry(updated);
      return ReturnResult.ok(
        message: 'Progress saved on this device. Sync will retry: $error',
        data: List.unmodifiable(_db.libraryEntries),
      );
    }
  }

  Future<ReturnResult<List<LibraryEntryModel>>> addNote({
    required String bookId,
    int? pageNumber,
    required String text,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return const ReturnResult.error('Sign in to add a private note.');
    }
    final idx = _db.libraryEntries.indexWhere((e) => e.book.id == bookId);
    if (idx == -1) return const ReturnResult.error('Book not in library.');
    if (text.trim().isEmpty) {
      return const ReturnResult.error('A note cannot be empty.');
    }
    final tempId = 'local_${DateTime.now().microsecondsSinceEpoch}';
    final note = ReadingNote(
      id: tempId,
      bookId: bookId,
      pageNumber: pageNumber,
      text: text.trim(),
      dateLabel: 'Just now',
    );
    final entry = _db.libraryEntries[idx].copyWith(
      notes: [note, ..._db.libraryEntries[idx].notes],
    );
    final payload = {
      'user_id': userId,
      'book_id': bookId,
      'page_number': pageNumber,
      'text': text.trim(),
      'local_note_id': tempId,
    };
    try {
      final row = await _supabase
          .from('reading_notes')
          .insert({
            'user_id': userId,
            'book_id': bookId,
            'page_number': pageNumber,
            'text': text.trim(),
          })
          .select()
          .single();
      final saved = _noteFromRow(Map<String, dynamic>.from(row));
      await _saveEntry(entry.copyWith(
        notes: [saved, ...entry.notes.where((item) => item.id != tempId)],
      ));
      return ReturnResult.ok(
        message: 'Reading note saved.',
        data: List.unmodifiable(_db.libraryEntries),
      );
    } on PostgrestException catch (error) {
      return ReturnResult.error(error.message);
    } on Exception catch (error) {
      if (error is AuthException) return ReturnResult.error(error.message);
      if (error is! ClientException && error is! TimeoutException) rethrow;
      await _db.enqueueMutation(
        type: 'reading_note_insert',
        bookId: bookId,
        payload: payload,
      );
      await _saveEntry(entry);
      return ReturnResult.ok(
        message: 'Note saved on this device. Sync will retry: $error',
        data: List.unmodifiable(_db.libraryEntries),
      );
    }
  }

  Future<ReturnResult<List<LibraryEntryModel>>> editNote({
    required String bookId,
    required String noteId,
    int? pageNumber,
    required String text,
  }) async {
    if (text.trim().isEmpty) {
      return const ReturnResult.error('A note cannot be empty.');
    }
    final idx = _db.libraryEntries.indexWhere((e) => e.book.id == bookId);
    if (idx == -1) return const ReturnResult.error('Book not in library.');
    final entry = _db.libraryEntries[idx];
    final oldNote = entry.notes.where((note) => note.id == noteId);
    if (oldNote.isEmpty) return const ReturnResult.error('Note not found.');
    final updatedNote = oldNote.first.copyWith(
      pageNumber: pageNumber,
      clearPageNumber: pageNumber == null,
      text: text.trim(),
      dateLabel: 'Edited just now',
    );
    final updatedEntry = entry.copyWith(
      notes: entry.notes
          .map((note) => note.id == noteId ? updatedNote : note)
          .toList(),
    );
    final payload = {
      'id': noteId,
      'page_number': pageNumber,
      'text': text.trim(),
    };
    try {
      await _supabase.from('reading_notes').update(
          {'page_number': pageNumber, 'text': text.trim()}).eq('id', noteId);
      await _saveEntry(updatedEntry);
      return ReturnResult.ok(
        message: 'Reading note updated.',
        data: List.unmodifiable(_db.libraryEntries),
      );
    } on PostgrestException catch (error) {
      return ReturnResult.error(error.message);
    } on Exception catch (error) {
      if (error is AuthException) return ReturnResult.error(error.message);
      if (error is! ClientException && error is! TimeoutException) rethrow;
      await _db.enqueueMutation(
        type: 'reading_note_update',
        bookId: bookId,
        payload: payload,
      );
      await _saveEntry(updatedEntry);
      return ReturnResult.ok(
        message: 'Note update saved on this device. Sync will retry: $error',
        data: List.unmodifiable(_db.libraryEntries),
      );
    }
  }

  Future<ReturnResult<List<LibraryEntryModel>>> deleteNote({
    required String bookId,
    required String noteId,
  }) async {
    final idx = _db.libraryEntries.indexWhere((e) => e.book.id == bookId);
    if (idx == -1) return const ReturnResult.error('Book not in library.');
    final entry = _db.libraryEntries[idx];
    if (!entry.notes.any((note) => note.id == noteId)) {
      return const ReturnResult.error('Note not found.');
    }
    final updatedEntry = entry.copyWith(
      notes: entry.notes.where((note) => note.id != noteId).toList(),
    );
    try {
      await _supabase.from('reading_notes').delete().eq('id', noteId);
      await _saveEntry(updatedEntry);
      return ReturnResult.ok(
        message: 'Note deleted.',
        data: List.unmodifiable(_db.libraryEntries),
      );
    } on PostgrestException catch (error) {
      return ReturnResult.error(error.message);
    } on Exception catch (error) {
      if (error is AuthException) return ReturnResult.error(error.message);
      if (error is! ClientException && error is! TimeoutException) rethrow;
      await _db.enqueueMutation(
        type: 'reading_note_delete',
        bookId: bookId,
        payload: {'id': noteId},
      );
      await _saveEntry(updatedEntry);
      return ReturnResult.ok(
        message: 'Note removal saved on this device. Sync will retry: $error',
        data: List.unmodifiable(_db.libraryEntries),
      );
    }
  }

  Future<ReturnResult<List<LibraryEntryModel>>> removeBook(
    String bookId,
  ) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return const ReturnResult.error('Sign in to update your library.');
    }
    final idx =
        _db.libraryEntries.indexWhere((entry) => entry.book.id == bookId);
    if (idx == -1) return const ReturnResult.error('Book not in library.');
    try {
      await _supabase
          .from('library_entries')
          .delete()
          .eq('user_id', userId)
          .eq('book_id', bookId);
      _db.libraryEntries.removeAt(idx);
      await _db.persistAll();
      return ReturnResult.ok(
        message: 'Removed book from library.',
        data: List.unmodifiable(_db.libraryEntries),
      );
    } on PostgrestException catch (error) {
      return ReturnResult.error(error.message);
    } on Exception catch (error) {
      if (error is AuthException) return ReturnResult.error(error.message);
      if (error is! ClientException && error is! TimeoutException) rethrow;
      await _db.enqueueMutation(
        type: 'library_entry_delete',
        bookId: bookId,
        payload: {'user_id': userId, 'book_id': bookId},
      );
      _db.libraryEntries.removeAt(idx);
      await _db.persistAll();
      return ReturnResult.ok(
        message: 'Removal saved on this device. Sync will retry: $error',
        data: List.unmodifiable(_db.libraryEntries),
      );
    }
  }

  Map<String, dynamic> _entryPayload(
    String userId,
    LibraryEntryModel entry,
  ) {
    return {
      'user_id': userId,
      'book_id': entry.book.id,
      'status': _databaseStatus(entry.status),
      'current_page': entry.currentPage,
      'custom_total_pages': entry.customTotalPages,
      'personal_rating': entry.personalRating,
      'completed_at': entry.status == ReadingStatus.finished
          ? DateTime.now().toUtc().toIso8601String()
          : null,
    };
  }

  String _databaseStatus(ReadingStatus status) {
    return switch (status) {
      ReadingStatus.reading => 'currently_reading',
      ReadingStatus.finished => 'completed',
      ReadingStatus.wantToRead => 'want_to_read',
    };
  }

  ReadingStatus _readingStatus(String status) {
    return switch (status) {
      'currently_reading' => ReadingStatus.reading,
      'completed' => ReadingStatus.finished,
      'want_to_read' || 'abandoned' => ReadingStatus.wantToRead,
      _ => ReadingStatus.wantToRead,
    };
  }

  BookModel _bookFromRow(Map<String, dynamic> row) {
    return BookModel(
      id: row['id'] as String,
      title: row['title'] as String,
      author: row['author'] as String,
      description: row['description'] as String? ?? '',
      genre: row['genre'] as String? ?? '',
      tags: (row['tags'] as List<dynamic>? ?? [])
          .map((tag) => tag.toString())
          .toList(),
      language: row['language'] as String? ?? '',
      year: (row['published_year'] as num?)?.toInt() ?? 0,
      pages: (row['pages'] as num?)?.toInt() ?? 0,
      averageRating: 0,
      ratingCount: 0,
      coverStartColor: Color(
        ((row['cover_start_color'] as num?)?.toInt() ?? 0xFFF6C619) &
            0xFFFFFFFF,
      ),
      coverEndColor: Color(
        ((row['cover_end_color'] as num?)?.toInt() ?? 0xFFD69F10) & 0xFFFFFFFF,
      ),
      coverTextColor: Color(
        ((row['cover_text_color'] as num?)?.toInt() ?? 0xFFFFFFFF) & 0xFFFFFFFF,
      ),
    );
  }

  ReadingNote _noteFromRow(Map<String, dynamic> row) {
    return ReadingNote(
      id: row['id'] as String,
      bookId: row['book_id'] as String,
      pageNumber: (row['page_number'] as num?)?.toInt(),
      text: row['text'] as String,
      dateLabel: _dateLabel(row['created_at'] as String?) ?? '',
    );
  }

  Future<void> _saveEntry(LibraryEntryModel entry) async {
    final index =
        _db.libraryEntries.indexWhere((item) => item.book.id == entry.book.id);
    if (index == -1) {
      _db.libraryEntries.insert(0, entry);
    } else {
      _db.libraryEntries[index] = entry;
    }
    _db.libraryCacheOwnerId = _supabase.auth.currentUser?.id;
    await _db.persistAll();
  }

  String? _dateLabel(String? value) {
    final date = DateTime.tryParse(value ?? '');
    if (date == null) return null;
    final difference = DateTime.now().difference(date);
    if (difference.inDays > 0) return '${difference.inDays} days ago';
    if (difference.inHours > 0) return '${difference.inHours} hours ago';
    if (difference.inMinutes > 0) return '${difference.inMinutes} minutes ago';
    return 'Just now';
  }
}
