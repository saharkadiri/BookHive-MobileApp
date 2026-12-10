import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/bloc/async_status.dart';
import '../../../core/models/book_model.dart';
import '../../../core/models/return_result.dart';
import '../../../core/models/user_model.dart';
import '../data/book_repository.dart';

sealed class BookCatalogEvent extends Equatable {
  const BookCatalogEvent();
  @override
  List<Object?> get props => [];
}

final class BooksLoadRequested extends BookCatalogEvent {
  const BooksLoadRequested();
}

final class HomeGenreChanged extends BookCatalogEvent {
  final String genre;
  const HomeGenreChanged(this.genre);
  @override
  List<Object?> get props => [genre];
}

final class DiscoverQueryChanged extends BookCatalogEvent {
  final String query;
  const DiscoverQueryChanged(this.query);
  @override
  List<Object?> get props => [query];
}

final class DiscoverSortChanged extends BookCatalogEvent {
  final String sortBy;
  const DiscoverSortChanged(this.sortBy);
  @override
  List<Object?> get props => [sortBy];
}

final class DiscoverFiltersApplied extends BookCatalogEvent {
  final String genre;
  final String language;
  final double minRating;
  final bool forSaleOnly;

  const DiscoverFiltersApplied({
    required this.genre,
    required this.language,
    required this.minRating,
    required this.forSaleOnly,
  });

  @override
  List<Object?> get props => [genre, language, minRating, forSaleOnly];
}

final class DiscoverFiltersReset extends BookCatalogEvent {
  const DiscoverFiltersReset();
}

final class BookRated extends BookCatalogEvent {
  final String bookId;
  final int rating;
  const BookRated({required this.bookId, required this.rating});
  @override
  List<Object?> get props => [bookId, rating];
}

final class BookCommentAdded extends BookCatalogEvent {
  final String bookId;
  final UserModel author;
  final int rating;
  final String comment;
  const BookCommentAdded({
    required this.bookId,
    required this.author,
    required this.rating,
    required this.comment,
  });
  @override
  List<Object?> get props => [bookId, author, rating, comment];
}

class BookCatalogState extends Equatable {
  final AsyncStatus status;
  final List<BookModel> books;
  final List<UserModel> readers;
  final String selectedHomeGenre;
  final String searchQuery;
  final String sortBy; // All, Name, Rate, Price, Date
  final String filterGenre;
  final String filterLanguage;
  final double filterMinRating;
  final bool filterForSaleOnly;
  final String? errorMessage;
  final ReturnResult<BookModel>? lastResult;

  const BookCatalogState({
    this.status = AsyncStatus.initial,
    this.books = const [],
    this.readers = const [],
    this.selectedHomeGenre = 'For you',
    this.searchQuery = '',
    this.sortBy = 'All',
    this.filterGenre = 'All genres',
    this.filterLanguage = 'All languages',
    this.filterMinRating = 0,
    this.filterForSaleOnly = false,
    this.errorMessage,
    this.lastResult,
  });

  int get activeFilterCount {
    int count = 0;
    if (filterGenre != 'All genres') count++;
    if (filterLanguage != 'All languages') count++;
    if (filterMinRating > 0) count++;
    if (filterForSaleOnly) count++;
    return count;
  }

  List<BookModel> get homeBooks {
    if (selectedHomeGenre == 'For you') return books;
    return books
        .where((b) =>
            b.genre.toLowerCase() == selectedHomeGenre.toLowerCase() ||
            b.tags.any(
                (t) => t.toLowerCase() == selectedHomeGenre.toLowerCase()))
        .toList();
  }

  List<BookModel> get discoverResults {
    final q = searchQuery.trim().toLowerCase();
    final list = books.where((b) {
      final queryOk = q.isEmpty ||
          b.title.toLowerCase().contains(q) ||
          b.author.toLowerCase().contains(q) ||
          b.genre.toLowerCase().contains(q) ||
          b.tags.any((t) => t.toLowerCase().contains(q));

      final genreOk = filterGenre == 'All genres' ||
          b.genre.toLowerCase() == filterGenre.toLowerCase() ||
          b.tags.any((t) =>
              t.toLowerCase().contains(filterGenre.toLowerCase()) ||
              filterGenre.toLowerCase().contains(t.toLowerCase()));

      final languageOk = filterLanguage == 'All languages' ||
          b.language.toLowerCase() == filterLanguage.toLowerCase();

      final ratingOk = b.averageRating >= filterMinRating;
      final saleOk = !filterForSaleOnly || b.lowestPriceDa != null;

      return queryOk && genreOk && languageOk && ratingOk && saleOk;
    }).toList();

    switch (sortBy) {
      case 'Name':
        list.sort((a, b) => a.title.compareTo(b.title));
        break;
      case 'Rate':
        list.sort((a, b) => b.averageRating.compareTo(a.averageRating));
        break;
      case 'Price':
        list.sort((a, b) =>
            (a.lowestPriceDa ?? 999999).compareTo(b.lowestPriceDa ?? 999999));
        break;
      case 'Date':
        list.sort((a, b) => b.year.compareTo(a.year));
        break;
    }
    return list;
  }

  BookModel? findById(String bookId) {
    try {
      return books.firstWhere((b) => b.id == bookId);
    } catch (_) {
      return null;
    }
  }

  UserModel? findReaderById(String userId) {
    try {
      return readers.firstWhere((r) => r.id == userId);
    } catch (_) {
      return null;
    }
  }

  BookCatalogState copyWith({
    AsyncStatus? status,
    List<BookModel>? books,
    List<UserModel>? readers,
    String? selectedHomeGenre,
    String? searchQuery,
    String? sortBy,
    String? filterGenre,
    String? filterLanguage,
    double? filterMinRating,
    bool? filterForSaleOnly,
    String? errorMessage,
    ReturnResult<BookModel>? lastResult,
  }) {
    return BookCatalogState(
      status: status ?? this.status,
      books: books ?? this.books,
      readers: readers ?? this.readers,
      selectedHomeGenre: selectedHomeGenre ?? this.selectedHomeGenre,
      searchQuery: searchQuery ?? this.searchQuery,
      sortBy: sortBy ?? this.sortBy,
      filterGenre: filterGenre ?? this.filterGenre,
      filterLanguage: filterLanguage ?? this.filterLanguage,
      filterMinRating: filterMinRating ?? this.filterMinRating,
      filterForSaleOnly: filterForSaleOnly ?? this.filterForSaleOnly,
      errorMessage: errorMessage,
      lastResult: lastResult,
    );
  }

  @override
  List<Object?> get props => [
        status,
        books,
        readers,
        selectedHomeGenre,
        searchQuery,
        sortBy,
        filterGenre,
        filterLanguage,
        filterMinRating,
        filterForSaleOnly,
        errorMessage,
        lastResult,
      ];
}

class BookCatalogBloc extends Bloc<BookCatalogEvent, BookCatalogState> {
  final BookRepository _bookRepository;

  BookCatalogBloc(this._bookRepository) : super(const BookCatalogState()) {
    on<BooksLoadRequested>(_onLoad);
    on<HomeGenreChanged>(
        (e, emit) => emit(state.copyWith(selectedHomeGenre: e.genre)));
    on<DiscoverQueryChanged>(
        (e, emit) => emit(state.copyWith(searchQuery: e.query)));
    on<DiscoverSortChanged>(
        (e, emit) => emit(state.copyWith(sortBy: e.sortBy)));
    on<DiscoverFiltersApplied>((e, emit) => emit(state.copyWith(
          filterGenre: e.genre,
          filterLanguage: e.language,
          filterMinRating: e.minRating,
          filterForSaleOnly: e.forSaleOnly,
        )));
    on<DiscoverFiltersReset>((_, emit) => emit(state.copyWith(
          filterGenre: 'All genres',
          filterLanguage: 'All languages',
          filterMinRating: 0,
          filterForSaleOnly: false,
        )));
    on<BookRated>(_onRate);
    on<BookCommentAdded>(_onAddComment);
  }

  Future<void> _onLoad(
    BooksLoadRequested event,
    Emitter<BookCatalogState> emit,
  ) async {
    emit(state.copyWith(status: AsyncStatus.loading));
    try {
      final books = await _bookRepository.fetchBooks();
      final readers = await _bookRepository.fetchReaders();
      emit(state.copyWith(
        status: AsyncStatus.success,
        books: books,
        readers: readers,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: AsyncStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onRate(
    BookRated event,
    Emitter<BookCatalogState> emit,
  ) async {
    final res = await _bookRepository.rateBook(
      bookId: event.bookId,
      rating: event.rating,
    );
    if (res.success && res.data != null) {
      final updated = res.data!;
      final updatedList =
          state.books.map((b) => b.id == updated.id ? updated : b).toList();
      emit(state.copyWith(books: updatedList, lastResult: res));
    } else {
      emit(state.copyWith(lastResult: res));
    }
  }

  Future<void> _onAddComment(
    BookCommentAdded event,
    Emitter<BookCatalogState> emit,
  ) async {
    final res = await _bookRepository.addComment(
      bookId: event.bookId,
      author: event.author,
      rating: event.rating,
      comment: event.comment,
    );
    if (res.success && res.data != null) {
      final updated = res.data!;
      final updatedList =
          state.books.map((b) => b.id == updated.id ? updated : b).toList();
      emit(state.copyWith(books: updatedList, lastResult: res));
    } else {
      emit(state.copyWith(lastResult: res));
    }
  }
}
