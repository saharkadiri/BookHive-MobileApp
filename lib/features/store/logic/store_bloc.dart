import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/bloc/async_status.dart';
import '../../../core/models/listing_model.dart';
import '../../../core/models/return_result.dart';
import '../../../core/services/media_service.dart';
import '../../../core/utils/network_errors.dart';
import '../data/store_repository.dart';

sealed class StoreEvent extends Equatable {
  const StoreEvent();
  @override
  List<Object?> get props => [];
}

final class StoreLoadRequested extends StoreEvent {
  const StoreLoadRequested();
}

final class StoreQueryChanged extends StoreEvent {
  final String query;
  const StoreQueryChanged(this.query);
  @override
  List<Object?> get props => [query];
}

final class StoreFilterChanged extends StoreEvent {
  final String filter;
  const StoreFilterChanged(this.filter);
  @override
  List<Object?> get props => [filter];
}

final class StoreFiltersApplied extends StoreEvent {
  final String listingType;
  final String genre;
  final String condition;
  final int? minPriceDa;
  final int? maxPriceDa;

  const StoreFiltersApplied({
    required this.listingType,
    required this.genre,
    required this.condition,
    this.minPriceDa,
    this.maxPriceDa,
  });

  @override
  List<Object?> get props =>
      [listingType, genre, condition, minPriceDa, maxPriceDa];
}

final class StoreFiltersReset extends StoreEvent {
  const StoreFiltersReset();
}

final class StoreListingAdded extends StoreEvent {
  final StoreListingModel listing;
  final PickedPhoto? photo;
  const StoreListingAdded(this.listing, {this.photo});
  @override
  List<Object?> get props => [listing, photo];
}

final class StoreListingUpdated extends StoreEvent {
  final StoreListingModel listing;
  final PickedPhoto? photo;
  const StoreListingUpdated(this.listing, {this.photo});
  @override
  List<Object?> get props => [listing, photo];
}

final class StoreListingRemoved extends StoreEvent {
  final StoreListingModel listing;
  const StoreListingRemoved(this.listing);
  @override
  List<Object?> get props => [listing];
}

final class StoreListingSaveToggled extends StoreEvent {
  final StoreListingModel listing;
  const StoreListingSaveToggled(this.listing);
  @override
  List<Object?> get props => [listing];
}

class StoreState extends Equatable {
  final AsyncStatus status;
  final List<StoreListingModel> listings;
  final String query;
  final String activeFilter;
  final String filterGenre;
  final String filterCondition;
  final int? minPriceDa;
  final int? maxPriceDa;
  final String? errorMessage;
  final ReturnResult<dynamic>? lastResult;

  const StoreState({
    this.status = AsyncStatus.initial,
    this.listings = const [],
    this.query = '',
    this.activeFilter = 'All listings',
    this.filterGenre = 'All genres',
    this.filterCondition = 'Any',
    this.minPriceDa,
    this.maxPriceDa,
    this.errorMessage,
    this.lastResult,
  });

  int get activeFilterCount {
    int count = 0;
    if (activeFilter != 'All listings') count++;
    if (filterGenre != 'All genres') count++;
    if (filterCondition != 'Any') count++;
    if (minPriceDa != null || maxPriceDa != null) count++;
    return count;
  }

  List<StoreListingModel> get browseListings {
    final q = query.trim().toLowerCase();
    final visible = listings.where((l) {
      if (l.status != ListingStatus.available) return false;
      final typeOk = activeFilter == 'All listings' ||
          (activeFilter == 'For sale' && l.isForSale) ||
          (activeFilter == 'For exchange' && l.isForExchange);

      final queryOk = q.isEmpty ||
          l.title.toLowerCase().contains(q) ||
          l.author.toLowerCase().contains(q) ||
          l.sellerName.toLowerCase().contains(q) ||
          l.sellerUsername.toLowerCase().contains(q);

      final genreOk = filterGenre == 'All genres' ||
          l.genre.toLowerCase().contains(filterGenre.toLowerCase());

      final condOk = filterCondition == 'Any' ||
          l.condition.toLowerCase() == filterCondition.toLowerCase();

      // A price range only makes sense for books that have a price.
      bool priceOk = l.isForSale || (minPriceDa == null && maxPriceDa == null);
      if (l.isForSale && l.priceDa != null) {
        if (minPriceDa != null && l.priceDa! < minPriceDa!) priceOk = false;
        if (maxPriceDa != null && l.priceDa! > maxPriceDa!) priceOk = false;
      }

      return typeOk && queryOk && genreOk && condOk && priceOk;
    });
    final unique = <String, StoreListingModel>{};
    for (final listing in visible) {
      unique.putIfAbsent(listing.id, () => listing);
    }
    return _boostedFirst(unique.values);
  }

  /// Premium Plus sellers come first; the order is otherwise unchanged.
  static List<StoreListingModel> _boostedFirst(
    Iterable<StoreListingModel> items,
  ) =>
      [
        ...items.where((l) => l.isBoosted),
        ...items.where((l) => !l.isBoosted),
      ];

  /// Listings of sellers with the Advertising package.
  List<StoreListingModel> sponsoredFor(String? viewerId) => listings
      .where((l) =>
          l.isSponsored &&
          l.status == ListingStatus.available &&
          l.sellerId != viewerId)
      .toList();

  List<StoreListingModel> get savedListings =>
      listings.where((l) => l.isSaved).toList();

  List<StoreListingModel> listingsForUser(String userId) {
    final unique = <String, StoreListingModel>{};
    for (final listing in listings.where((l) => l.sellerId == userId)) {
      unique.putIfAbsent(listing.id, () => listing);
    }
    return unique.values.toList();
  }

  List<StoreListingModel> sellersForBook(String bookId) {
    final unique = <String, StoreListingModel>{};
    for (final listing in listings.where((l) =>
        l.bookId == bookId &&
        l.isForSale &&
        l.status == ListingStatus.available)) {
      unique.putIfAbsent(listing.id, () => listing);
    }
    final byPrice = unique.values.toList()
      ..sort((a, b) => (a.priceDa ?? 0).compareTo(b.priceDa ?? 0));
    return _boostedFirst(byPrice);
  }

  StoreListingModel? findById(String id) {
    for (final listing in listings) {
      if (listing.id == id) return listing;
    }
    return null;
  }

  StoreState copyWith({
    AsyncStatus? status,
    List<StoreListingModel>? listings,
    String? query,
    String? activeFilter,
    String? filterGenre,
    String? filterCondition,
    int? minPriceDa,
    int? maxPriceDa,
    bool clearPriceBounds = false,
    String? errorMessage,
    ReturnResult<dynamic>? lastResult,
  }) {
    return StoreState(
      status: status ?? this.status,
      listings: listings ?? this.listings,
      query: query ?? this.query,
      activeFilter: activeFilter ?? this.activeFilter,
      filterGenre: filterGenre ?? this.filterGenre,
      filterCondition: filterCondition ?? this.filterCondition,
      minPriceDa: clearPriceBounds ? minPriceDa : (minPriceDa ?? this.minPriceDa),
      maxPriceDa: clearPriceBounds ? maxPriceDa : (maxPriceDa ?? this.maxPriceDa),
      errorMessage: errorMessage,
      lastResult: lastResult,
    );
  }

  @override
  List<Object?> get props => [
        status,
        listings,
        query,
        activeFilter,
        filterGenre,
        filterCondition,
        minPriceDa,
        maxPriceDa,
        errorMessage,
        lastResult,
      ];
}

class StoreBloc extends Bloc<StoreEvent, StoreState> {
  final StoreRepository _storeRepository;

  StoreBloc(this._storeRepository) : super(const StoreState()) {
    on<StoreLoadRequested>(_onLoad);
    on<StoreQueryChanged>((e, emit) => emit(state.copyWith(query: e.query)));
    on<StoreFilterChanged>(
        (e, emit) => emit(state.copyWith(activeFilter: e.filter)));
    on<StoreFiltersApplied>((e, emit) => emit(state.copyWith(
          activeFilter: e.listingType,
          filterGenre: e.genre,
          filterCondition: e.condition,
          minPriceDa: e.minPriceDa,
          maxPriceDa: e.maxPriceDa,
          clearPriceBounds: true,
        )));
    on<StoreFiltersReset>((_, emit) => emit(state.copyWith(
          activeFilter: 'All listings',
          filterGenre: 'All genres',
          filterCondition: 'Any',
          clearPriceBounds: true,
        )));
    on<StoreListingAdded>(_onAdd);
    on<StoreListingUpdated>(_onUpdate);
    on<StoreListingRemoved>(_onRemove);
    on<StoreListingSaveToggled>(_onToggleSaved);
  }

  Future<void> _onLoad(
    StoreLoadRequested event,
    Emitter<StoreState> emit,
  ) async {
    emit(state.copyWith(status: AsyncStatus.loading));
    try {
      final items = await _storeRepository.fetchListings();
      emit(state.copyWith(status: AsyncStatus.success, listings: items));
    } catch (e) {
      emit(state.copyWith(
        status: AsyncStatus.failure,
        errorMessage: errorMessage(e),
      ));
    }
  }

  Future<void> _onAdd(
    StoreListingAdded event,
    Emitter<StoreState> emit,
  ) async {
    emit(state.copyWith(status: AsyncStatus.loading));
    final res = await _storeRepository.addListing(
      event.listing,
      photo: event.photo,
    );
    final nextListings = res.success && res.data != null
        ? [
            res.data!,
            ...state.listings.where((item) => item.id != res.data!.id),
          ]
        : state.listings;
    emit(state.copyWith(
      status: res.success ? AsyncStatus.success : AsyncStatus.failure,
      listings: nextListings,
      errorMessage: res.success ? null : res.message,
      lastResult: res,
    ));
  }

  Future<void> _onUpdate(
    StoreListingUpdated event,
    Emitter<StoreState> emit,
  ) async {
    emit(state.copyWith(status: AsyncStatus.loading));
    final res = await _storeRepository.updateListing(
      event.listing,
      photo: event.photo,
    );
    final updated = res.data;
    final next = res.success && updated != null
        ? state.listings.map((l) => l.id == updated.id ? updated : l).toList()
        : state.listings;
    emit(state.copyWith(
      status: res.success ? AsyncStatus.success : AsyncStatus.failure,
      listings: next,
      errorMessage: res.success ? null : res.message,
      lastResult: res,
    ));
  }

  Future<void> _onRemove(
    StoreListingRemoved event,
    Emitter<StoreState> emit,
  ) async {
    emit(state.copyWith(status: AsyncStatus.loading));
    final res = await _storeRepository.removeListing(event.listing);
    final next = res.success
        ? state.listings.where((l) => l.id != event.listing.id).toList()
        : state.listings;
    emit(state.copyWith(
      status: res.success ? AsyncStatus.success : AsyncStatus.failure,
      listings: next,
      errorMessage: res.success ? null : res.message,
      lastResult: res,
    ));
  }

  Future<void> _onToggleSaved(
    StoreListingSaveToggled event,
    Emitter<StoreState> emit,
  ) async {
    final res = await _storeRepository.toggleSaved(event.listing);
    emit(state.copyWith(
      listings: [
        for (final listing in state.listings)
          listing.id == event.listing.id ? res.data ?? listing : listing,
      ],
      errorMessage: res.success ? null : res.message,
      lastResult: res,
    ));
  }
}
