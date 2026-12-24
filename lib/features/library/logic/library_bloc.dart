import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/bloc/async_status.dart';
import '../../../core/models/book_model.dart';
import '../../../core/models/library_entry_model.dart';
import '../../../core/models/return_result.dart';
import '../../../core/utils/network_errors.dart';
import '../data/library_repository.dart';

sealed class LibraryEvent extends Equatable {
  const LibraryEvent();
  @override
  List<Object?> get props => [];
}

final class LibraryLoadRequested extends LibraryEvent {
  /// Clears the shelves first, for when another account signs in.
  final bool reset;
  const LibraryLoadRequested({this.reset = false});
  @override
  List<Object?> get props => [reset];
}

final class LibraryStatusUpdated extends LibraryEvent {
  final BookModel book;
  final ReadingStatus status;
  final ReadingPace pace;
  const LibraryStatusUpdated({
    required this.book,
    required this.status,
    this.pace = ReadingPace.active,
  });
  @override
  List<Object?> get props => [book, status, pace];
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

final class LibraryNoteSharingChanged extends LibraryEvent {
  final String bookId;
  final String noteId;
  final bool isShared;

  const LibraryNoteSharingChanged({
    required this.bookId,
    required this.noteId,
    required this.isShared,
  });

  @override
  List<Object?> get props => [bookId, noteId, isShared];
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

  /// Books being read now, without the paused and abandoned ones.
  List<LibraryEntryModel> get activeReading =>
      reading.where((e) => e.pace == ReadingPace.active).toList();

  int finishedIn(int year, [int? month]) => finished.where((e) {
        final date = e.completedAt;
        return date != null &&
            date.year == year &&
            (month == null || date.month == month);
      }).length;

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
    for (final entry in entries) {
      if (entry.book.id == bookId) return entry;
    }
    return null;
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

  /// Null until the reader has rated a finished book.
  double? get averagePersonalRating {
    final ratings =
        finished.map((e) => e.personalRating).whereType<int>().toList();
    if (ratings.isEmpty) return null;
    return ratings.reduce((a, b) => a + b) / ratings.length;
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
  final LibraryRepository _repository;

  LibraryBloc(this._repository) : super(const LibraryState()) {
    on<LibraryLoadRequested>(_onLoad);
    on<LibraryStatusUpdated>(
      (event, emit) async => _emitResult(
        emit,
        await _repository.setBookStatus(
          book: event.book,
          status: event.status,
          pace: event.pace,
        ),
      ),
    );
    on<LibraryProgressUpdated>(
      (event, emit) async => _emitResult(
        emit,
        await _repository.updateProgress(
          bookId: event.bookId,
          currentPage: event.currentPage,
          customTotalPages: event.customTotalPages,
        ),
      ),
    );
    on<LibraryNoteAdded>(
      (event, emit) async => _emitResult(
        emit,
        await _repository.addNote(
          bookId: event.bookId,
          pageNumber: event.pageNumber,
          text: event.text,
        ),
      ),
    );
    on<LibraryNoteEdited>(
      (event, emit) async => _emitResult(
        emit,
        await _repository.editNote(
          bookId: event.bookId,
          noteId: event.noteId,
          pageNumber: event.pageNumber,
          text: event.text,
        ),
      ),
    );
    on<LibraryNoteSharingChanged>(
      (event, emit) async => _emitResult(
        emit,
        await _repository.setNoteShared(
          bookId: event.bookId,
          noteId: event.noteId,
          isShared: event.isShared,
        ),
      ),
    );
    on<LibraryNoteDeleted>(
      (event, emit) async => _emitResult(
        emit,
        await _repository.deleteNote(
          bookId: event.bookId,
          noteId: event.noteId,
        ),
      ),
    );
    on<LibraryBookRemoved>(
      (event, emit) async => _emitResult(
        emit,
        await _repository.removeBook(event.bookId),
      ),
    );
  }

  Future<void> _onLoad(
    LibraryLoadRequested event,
    Emitter<LibraryState> emit,
  ) async {
    emit(state.copyWith(
      status: AsyncStatus.loading,
      entries: event.reset ? const [] : null,
    ));
    try {
      final entries = await _repository.fetchLibrary();
      emit(state.copyWith(status: AsyncStatus.success, entries: entries));
    } catch (error) {
      emit(state.copyWith(
        status: AsyncStatus.failure,
        errorMessage: errorMessage(error),
      ));
    }
  }

  void _emitResult(Emitter<LibraryState> emit, LibraryResult result) {
    emit(state.copyWith(
      status: result.success ? AsyncStatus.success : AsyncStatus.failure,
      entries: result.data,
      errorMessage: result.success ? null : result.message,
      lastResult: result,
    ));
  }
}
