import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/bloc/async_status.dart';
import '../../../core/models/book_model.dart';
import '../../../core/models/return_result.dart';
import '../../../core/models/user_model.dart';
import '../../../core/utils/network_errors.dart';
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

/// What the text in the search field is compared with.
enum BookSearchField { all, title, author, isbn }

final class DiscoverSearchFieldChanged extends BookCatalogEvent {
  final BookSearchField field;
  const DiscoverSearchFieldChanged(this.field);
  @override
  List<Object?> get props => [field];
}

/// Switches the Search page between books and readers.
final class DiscoverTabChanged extends BookCatalogEvent {
  final bool showReaders;
  const DiscoverTabChanged({required this.showReaders});
  @override
  List<Object?> get props => [showReaders];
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
  final String author;
  final int? minPriceDa;
  final int? maxPriceDa;

  const DiscoverFiltersApplied({
    required this.genre,
    required this.language,
    required this.minRating,
    required this.forSaleOnly,
    this.author = '',
    this.minPriceDa,
    this.maxPriceDa,
  });

  @override
  List<Object?> get props => [
        genre,
        language,
        minRating,
        forSaleOnly,
        author,
        minPriceDa,
        maxPriceDa,
      ];
}

final class DiscoverFiltersReset extends BookCatalogEvent {
  const DiscoverFiltersReset();
}

final class BookRated extends BookCatalogEvent {
  final String bookId;
  final UserModel author;
  final int rating;
  const BookRated({
    required this.bookId,
    required this.author,
    required this.rating,
  });
  @override
  List<Object?> get props => [bookId, author, rating];
}

final class BookReviewLikeToggled extends BookCatalogEvent {
  final BookReview review;
  const BookReviewLikeToggled(this.review);
  @override
  List<Object?> get props => [review];
}

final class BookAddRequested extends BookCatalogEvent {
  final NewBook book;
  const BookAddRequested(this.book);
  @override
  List<Object?> get props => [book];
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
  final BookSearchField searchField;
  final bool showReaders;
  final String sortBy; // All, Name, Rate, Price, Date
  final String filterGenre;
  final String filterLanguage;
  final double filterMinRating;
  final bool filterForSaleOnly;
  final String filterAuthor;
  final int? filterMinPriceDa;
  final int? filterMaxPriceDa;
  final String? errorMessage;
  final ReturnResult<BookModel>? lastResult;

  const BookCatalogState({
    this.status = AsyncStatus.initial,
    this.books = const [],
    this.readers = const [],
    this.selectedHomeGenre = 'For you',
    this.searchQuery = '',
    this.searchField = BookSearchField.all,
    this.showReaders = false,
    this.sortBy = 'All',
    this.filterGenre = 'All genres',
    this.filterLanguage = 'All languages',
    this.filterMinRating = 0,
    this.filterForSaleOnly = false,
    this.filterAuthor = '',
    this.filterMinPriceDa,
    this.filterMaxPriceDa,
    this.errorMessage,
    this.lastResult,
  });

  int get activeFilterCount {
    int count = 0;
    if (filterGenre != 'All genres') count++;
    if (filterLanguage != 'All languages') count++;
    if (filterMinRating > 0) count++;
    if (filterForSaleOnly) count++;
    if (filterAuthor.isNotEmpty) count++;
    if (filterMinPriceDa != null || filterMaxPriceDa != null) count++;
    return count;
  }

  List<BookModel> get homeBooks {
    if (selectedHomeGenre == 'For you') return books;
    return books
        .where((b) =>
            b.genre.toLowerCase() == selectedHomeGenre.toLowerCase() ||
            b.tags
                .any((t) => t.toLowerCase() == selectedHomeGenre.toLowerCase()))
        .toList();
  }

  List<BookModel> get discoverResults {
    final author = filterAuthor.trim().toLowerCase();
    final list = books.where((b) {
      final genreOk = filterGenre == 'All genres' ||
          b.genre.toLowerCase() == filterGenre.toLowerCase() ||
          b.tags.any((t) =>
              t.toLowerCase().contains(filterGenre.toLowerCase()) ||
              filterGenre.toLowerCase().contains(t.toLowerCase()));

      final languageOk = filterLanguage == 'All languages' ||
          b.language.toLowerCase() == filterLanguage.toLowerCase();

      final ratingOk = b.averageRating >= filterMinRating;
      final saleOk = !filterForSaleOnly || b.lowestPriceDa != null;

      final authorOk =
          author.isEmpty || b.author.toLowerCase().contains(author);
      final price = b.lowestPriceDa;
      final minOk = filterMinPriceDa == null ||
          (price != null && price >= filterMinPriceDa!);
      final maxOk = filterMaxPriceDa == null ||
          (price != null && price <= filterMaxPriceDa!);

      return _matchesSearch(b) &&
          genreOk &&
          languageOk &&
          ratingOk &&
          saleOk &&
          authorOk &&
          minOk &&
          maxOk;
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
        final oldest = DateTime.fromMillisecondsSinceEpoch(0);
        list.sort(
          (a, b) => (b.addedAt ?? oldest).compareTo(a.addedAt ?? oldest),
        );
        break;
    }
    return list;
  }

  bool _matchesSearch(BookModel book) {
    final query = searchQuery.trim().toLowerCase();
    if (query.isEmpty) return true;
    final inTitle = book.title.toLowerCase().contains(query);
    final inAuthor = book.author.toLowerCase().contains(query);
    final isbn = _plainIsbn(query);
    final inIsbn = isbn.isNotEmpty && _plainIsbn(book.isbn).contains(isbn);
    return switch (searchField) {
      BookSearchField.title => inTitle,
      BookSearchField.author => inAuthor,
      BookSearchField.isbn => inIsbn,
      // A short number is more likely part of a title, such as "1984".
      BookSearchField.all =>
        inTitle || inAuthor || (isbn.length >= 4 && inIsbn),
    };
  }

  /// ISBNs are written with and without dashes or spaces.
  static String _plainIsbn(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[\s-]'), '');

  /// Readers matching the search. By rate, readers without ratings are last.
  List<UserModel> readerResults(String sortBy) {
    final query = searchQuery.trim().toLowerCase();
    final list = readers
        .where((r) =>
            query.isEmpty ||
            r.fullName.toLowerCase().contains(query) ||
            r.username.toLowerCase().contains(query))
        .toList();
    switch (sortBy) {
      case 'Name':
        list.sort((a, b) => a.fullName.compareTo(b.fullName));
      case 'Books read':
        list.sort((a, b) => b.booksRead.compareTo(a.booksRead));
      case 'Rate':
        double rate(UserModel r) =>
            r.sellerReviewCount == 0 ? -1 : r.sellerRating;
        list.sort((a, b) => rate(b).compareTo(rate(a)));
    }
    return list;
  }

  BookModel? findById(String bookId) {
    for (final book in books) {
      if (book.id == bookId) return book;
    }
    return null;
  }

  UserModel? findReaderById(String userId) {
    for (final reader in readers) {
      if (reader.id == userId) return reader;
    }
    return null;
  }

  BookCatalogState copyWith({
    AsyncStatus? status,
    List<BookModel>? books,
    List<UserModel>? readers,
    String? selectedHomeGenre,
    String? searchQuery,
    BookSearchField? searchField,
    bool? showReaders,
    String? sortBy,
    String? filterGenre,
    String? filterLanguage,
    double? filterMinRating,
    bool? filterForSaleOnly,
    String? filterAuthor,
    (int?, int?)? filterPrice,
    String? errorMessage,
    ReturnResult<BookModel>? lastResult,
  }) {
    return BookCatalogState(
      status: status ?? this.status,
      books: books ?? this.books,
      readers: readers ?? this.readers,
      selectedHomeGenre: selectedHomeGenre ?? this.selectedHomeGenre,
      searchQuery: searchQuery ?? this.searchQuery,
      searchField: searchField ?? this.searchField,
      showReaders: showReaders ?? this.showReaders,
      sortBy: sortBy ?? this.sortBy,
      filterGenre: filterGenre ?? this.filterGenre,
      filterLanguage: filterLanguage ?? this.filterLanguage,
      filterMinRating: filterMinRating ?? this.filterMinRating,
      filterForSaleOnly: filterForSaleOnly ?? this.filterForSaleOnly,
      filterAuthor: filterAuthor ?? this.filterAuthor,
      filterMinPriceDa: filterPrice == null ? filterMinPriceDa : filterPrice.$1,
      filterMaxPriceDa: filterPrice == null ? filterMaxPriceDa : filterPrice.$2,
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
        searchField,
        showReaders,
        sortBy,
        filterGenre,
        filterLanguage,
        filterMinRating,
        filterForSaleOnly,
        filterAuthor,
        filterMinPriceDa,
        filterMaxPriceDa,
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
    on<DiscoverSearchFieldChanged>(
        (e, emit) => emit(state.copyWith(searchField: e.field)));
    on<DiscoverTabChanged>(
        (e, emit) => emit(state.copyWith(showReaders: e.showReaders)));
    on<DiscoverSortChanged>(
        (e, emit) => emit(state.copyWith(sortBy: e.sortBy)));
    on<DiscoverFiltersApplied>((e, emit) => emit(state.copyWith(
          // The filters are about books.
          showReaders: false,
          filterGenre: e.genre,
          filterLanguage: e.language,
          filterMinRating: e.minRating,
          filterForSaleOnly: e.forSaleOnly,
          filterAuthor: e.author.trim(),
          filterPrice: (e.minPriceDa, e.maxPriceDa),
        )));
    on<DiscoverFiltersReset>((_, emit) => emit(state.copyWith(
          filterGenre: 'All genres',
          filterLanguage: 'All languages',
          filterMinRating: 0,
          filterForSaleOnly: false,
          filterAuthor: '',
          filterPrice: (null, null),
        )));
    on<BookRated>(
      (event, emit) async => _emitBook(
        emit,
        await _bookRepository.rateBook(
          bookId: event.bookId,
          author: event.author,
          rating: event.rating,
        ),
      ),
    );
    on<BookCommentAdded>(
      (event, emit) async => _emitBook(
        emit,
        await _bookRepository.addComment(
          bookId: event.bookId,
          author: event.author,
          rating: event.rating,
          comment: event.comment,
        ),
      ),
    );
    on<BookReviewLikeToggled>(
      (event, emit) async => _emitBook(
        emit,
        await _bookRepository.toggleReviewLike(event.review),
      ),
    );
    on<BookAddRequested>(
      (event, emit) async =>
          _emitBook(emit, await _bookRepository.addBook(event.book)),
    );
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
        errorMessage: errorMessage(e),
      ));
    }
  }

  void _emitBook(
    Emitter<BookCatalogState> emit,
    ReturnResult<BookModel> result,
  ) {
    final updated = result.data;
    emit(state.copyWith(
      books: updated == null
          ? null
          : state.findById(updated.id) == null
              ? [updated, ...state.books]
              : [
                  for (final book in state.books)
                    book.id == updated.id ? updated : book,
                ],
      lastResult: result,
    ));
  }
}
