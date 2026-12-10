import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'async_status.dart';

/// Reusable state
class SearchableListState<T> extends Equatable {
  final AsyncStatus status;
  final List<T> allItems;
  final List<T> filteredItems;
  final String query;
  final String activeFilter;
  final String sortBy;
   final String? errorMessage;
  const SearchableListState({
    this.status = AsyncStatus.initial,
    this.allItems = const [],
    this.filteredItems = const [],
    this.query = '',
    this.activeFilter = 'All',
    this.sortBy = 'All',
    this.errorMessage,
  });

  bool get isEmpty => status.isSuccess && filteredItems.isEmpty;

  SearchableListState<T> copyWith({
    AsyncStatus? status,
    List<T>? allItems,
    List<T>? filteredItems,
    String? query,
    String? activeFilter,
    String? sortBy,
    String? errorMessage,
  }) {
    return SearchableListState<T>(
      status: status ?? this.status,
      allItems: allItems ?? this.allItems,
      filteredItems: filteredItems ?? this.filteredItems,
      query: query ?? this.query,
      activeFilter: activeFilter ?? this.activeFilter,
      sortBy: sortBy ?? this.sortBy,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        allItems,
        filteredItems,
        query,
        activeFilter,
        sortBy,
        errorMessage,
      ];
}

/// Generic reusable Cubit eliminating repetitive search/filter/sort boilerplate
/// across Discovery, Store Browse, Want to Read, and Finished Reading.
class SearchableListCubit<T> extends Cubit<SearchableListState<T>> {
  final Future<List<T>> Function() loader;
  final bool Function(T item, String query) matchesQuery;
  final bool Function(T item, String filter)? matchesFilter;
  final int Function(T a, T b, String sortBy)? comparator;

  SearchableListCubit({
    required this.loader,
    required this.matchesQuery,
    this.matchesFilter,
    this.comparator,
    String initialFilter = 'All',
  }) : super(SearchableListState<T>(activeFilter: initialFilter));

  Future<void> load() async {
    emit(state.copyWith(status: AsyncStatus.loading));
    try {
      final items = await loader();
      _emitFiltered(
        allItems: items,
        status: AsyncStatus.success,
      );
    } catch (e) {
      emit(state.copyWith(
        status: AsyncStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  void setItems(List<T> items) {
    _emitFiltered(allItems: items, status: AsyncStatus.success);
  }

  void updateQuery(String query) {
    _emitFiltered(query: query);
  }

  void updateFilter(String filter) {
    _emitFiltered(activeFilter: filter);
  }

  void updateSort(String sortBy) {
    _emitFiltered(sortBy: sortBy);
  }

  void clearSearch() {
    _emitFiltered(query: '');
  }

  void resetAll({String defaultFilter = 'All'}) {
    _emitFiltered(query: '', activeFilter: defaultFilter, sortBy: 'All');
  }

  void _emitFiltered({
    List<T>? allItems,
    String? query,
    String? activeFilter,
    String? sortBy,
    AsyncStatus? status,
  }) {
    final source = allItems ?? state.allItems;
    final q = (query ?? state.query).trim().toLowerCase();
    final f = activeFilter ?? state.activeFilter;
    final s = sortBy ?? state.sortBy;

    final result = source.where((item) {
      final queryOk = q.isEmpty || matchesQuery(item, q);
      final filterOk =
          matchesFilter == null || matchesFilter!(item, f);
      return queryOk && filterOk;
    }).toList();

    if (comparator != null && s != 'All') {
      result.sort((a, b) => comparator!(a, b, s));
    }
    emit(state.copyWith(
      status: status ?? state.status,
      allItems: source,
      filteredItems: result,
      query: query ?? state.query,
      activeFilter: f,
      sortBy: s,
    ));
  }
}
