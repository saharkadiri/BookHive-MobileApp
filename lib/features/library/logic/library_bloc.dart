import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/bloc/async_status.dart';
import '../../../core/models/book_model.dart';
import '../../../core/models/library_entry_model.dart';
import '../../../core/models/return_result.dart';
import '../data/library_repository.dart';

sealed class LibraryEvent extends Equatable {
  const LibraryEvent();
  @override
  List<Object?> get props => [];
}

final class LibraryLoadRequested extends LibraryEvent {
  const LibraryLoadRequested();
}

final class LibraryStatusUpdated extends LibraryEvent {
  final BookModel book;
  final ReadingStatus status;
  const LibraryStatusUpdated({required this.book, required this.status});
  @override
  List<Object?> get props => [book, status];
}

final class LibraryProgressUpdated extends LibraryEvent {
  final String bookId;
  final int currentPage;
  final int? customTotalPages;

  const LibraryProgressUpdated({
    required this.bookId,
    required this.currentPage,
    this.customTotalPages,
  });

  @override
  List<Object?> get props => [bookId, currentPage, customTotalPages];
}

final class LibraryNoteAdded extends LibraryEvent {
  final String bookId;
  final int? pageNumber;
  final String text;

  const LibraryNoteAdded({
    required this.bookId,
    this.pageNumber,
    required this.text,
  });

  @override
  List<Object?> get props => [bookId, pageNumber, text];
}

final class LibraryNoteEdited extends LibraryEvent {
  final String bookId;
  final String noteId;
  final int? pageNumber;
  final String text;

  const LibraryNoteEdited({
    required this.bookId,
    required this.noteId,
    this.pageNumber,
    required this.text,
  });

  @override
  List<Object?> get props => [bookId, noteId, pageNumber, text];
}

final class LibraryNoteDeleted extends LibraryEvent {
  final String bookId;
  final String noteId;

  const LibraryNoteDeleted({required this.bookId, required this.noteId});

  @override
  List<Object?> get props => [bookId, noteId];
}

final class LibraryBookRemoved extends LibraryEvent {
  final String bookId;
  const LibraryBookRemoved(this.bookId);
  @override
  List<Object?> get props => [bookId];
}

class LibraryState extends Equatable {
  final AsyncStatus status;
  final List<LibraryEntryModel> entries;
  final String? errorMessage;
  final ReturnResult<List<LibraryEntryModel>>? lastResult;

  const LibraryState({
    this.status = AsyncStatus.initial,
    this.entries = const [],
    this.errorMessage,
    this.lastResult,
  });

  List<LibraryEntryModel> get reading =>
      entries.where((e) => e.status == ReadingStatus.reading).toList();

  List<LibraryEntryModel> get finished =>
      entries.where((e) => e.status == ReadingStatus.finished).toList();

  List<LibraryEntryModel> get wantToRead =>
      entries.where((e) => e.status == ReadingStatus.wantToRead).toList();

  List<LibraryEntryModel> byStatus(ReadingStatus shelf) {
    switch (shelf) {
      case ReadingStatus.reading:
        return reading;
      case ReadingStatus.finished:
        return finished;
      case ReadingStatus.wantToRead:
        return wantToRead;
    }
  }

  LibraryEntryModel? entryForBook(String bookId) {
    try {
      return entries.firstWhere((e) => e.book.id == bookId);
    } catch (_) {
      return null;
    }
  }

  ReadingStatus? statusForBook(String bookId) => entryForBook(bookId)?.status;

  int get totalPagesRead {
    var pages = 0;
    for (final e in entries) {
      if (e.status == ReadingStatus.finished) {
        pages += e.totalPages;
      } else if (e.status == ReadingStatus.reading) {
        pages += e.currentPage;
      }
    }
    return pages;
  }

  double get averagePersonalRating {
    final rated = finished.where((e) => e.personalRating != null).toList();
    if (rated.isEmpty) return 4.3;
    final sum = rated.fold<int>(0, (acc, e) => acc + (e.personalRating ?? 0));
    return double.parse((sum / rated.length).toStringAsFixed(1));
  }

  LibraryState copyWith({
    AsyncStatus? status,
    List<LibraryEntryModel>? entries,
    String? errorMessage,
    ReturnResult<List<LibraryEntryModel>>? lastResult,
  }) {
    return LibraryState(
      status: status ?? this.status,
      entries: entries ?? this.entries,
      errorMessage: errorMessage,
      lastResult: lastResult,
    );
  }

  @override
  List<Object?> get props => [status, entries, errorMessage, lastResult];
}

class LibraryBloc extends Bloc<LibraryEvent, LibraryState> {
  final LibraryRepository _libraryRepository;

  LibraryBloc(this._libraryRepository) : super(const LibraryState()) {
    on<LibraryLoadRequested>(_onLoad);
    on<LibraryStatusUpdated>(_onUpdateStatus);
    on<LibraryProgressUpdated>(_onUpdateProgress);
    on<LibraryNoteAdded>(_onAddNote);
    on<LibraryNoteEdited>(_onEditNote);
    on<LibraryNoteDeleted>(_onDeleteNote);
    on<LibraryBookRemoved>(_onRemove);
  }

  Future<void> _onLoad(
    LibraryLoadRequested event,
    Emitter<LibraryState> emit,
  ) async {
    // Never display another account's shelf while the signed-in user's entries
    // are being fetched.
    emit(state.copyWith(status: AsyncStatus.loading, entries: const []));
    try {
      final entries = await _libraryRepository.fetchLibrary();
      emit(state.copyWith(status: AsyncStatus.success, entries: entries));
    } catch (e) {
      emit(state.copyWith(
        status: AsyncStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onUpdateStatus(
    LibraryStatusUpdated event,
    Emitter<LibraryState> emit,
  ) async {
    final res = await _libraryRepository.setBookStatus(
      book: event.book,
      status: event.status,
    );
    emit(state.copyWith(
      status: res.success ? AsyncStatus.success : AsyncStatus.failure,
      entries: res.data ?? state.entries,
      lastResult: res,
    ));
  }

  Future<void> _onUpdateProgress(
    LibraryProgressUpdated event,
    Emitter<LibraryState> emit,
  ) async {
    final res = await _libraryRepository.updateProgress(
      bookId: event.bookId,
      currentPage: event.currentPage,
      customTotalPages: event.customTotalPages,
    );
    emit(state.copyWith(
      status: res.success ? AsyncStatus.success : AsyncStatus.failure,
      entries: res.data ?? state.entries,
      lastResult: res,
    ));
  }

  Future<void> _onAddNote(
    LibraryNoteAdded event,
    Emitter<LibraryState> emit,
  ) async {
    final res = await _libraryRepository.addNote(
      bookId: event.bookId,
      pageNumber: event.pageNumber,
      text: event.text,
    );
    emit(state.copyWith(
      status: res.success ? AsyncStatus.success : AsyncStatus.failure,
      entries: res.data ?? state.entries,
      lastResult: res,
    ));
  }

  Future<void> _onEditNote(
    LibraryNoteEdited event,
    Emitter<LibraryState> emit,
  ) async {
    final res = await _libraryRepository.editNote(
      bookId: event.bookId,
      noteId: event.noteId,
      pageNumber: event.pageNumber,
      text: event.text,
    );
    emit(state.copyWith(
      status: res.success ? AsyncStatus.success : AsyncStatus.failure,
      entries: res.data ?? state.entries,
      lastResult: res,
    ));
  }

  Future<void> _onDeleteNote(
    LibraryNoteDeleted event,
    Emitter<LibraryState> emit,
  ) async {
    final res = await _libraryRepository.deleteNote(
      bookId: event.bookId,
      noteId: event.noteId,
    );
    emit(state.copyWith(
      status: res.success ? AsyncStatus.success : AsyncStatus.failure,
      entries: res.data ?? state.entries,
      lastResult: res,
    ));
  }

  Future<void> _onRemove(
    LibraryBookRemoved event,
    Emitter<LibraryState> emit,
  ) async {
    final res = await _libraryRepository.removeBook(event.bookId);
    emit(state.copyWith(
      status: res.success ? AsyncStatus.success : AsyncStatus.failure,
      entries: res.data ?? state.entries,
      lastResult: res,
    ));
  }
}
