import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/bloc/async_status.dart';
import '../../../core/models/package_model.dart';
import '../../../core/models/return_result.dart';
import '../../../core/utils/network_errors.dart';
import '../data/package_repository.dart';

class PackagesState extends Equatable {
  final AsyncStatus status;
  final List<PackagePrice> prices;
  final List<PackageOrder> orders;
  final String? errorMessage;

  const PackagesState({
    this.status = AsyncStatus.initial,
    this.prices = const [],
    this.orders = const [],
    this.errorMessage,
  });

  /// Premium readers do not see sponsored listings.
  bool get isAdFree => orders.any(
        (o) => o.package != BookHivePackage.advertising && o.isRunning(),
      );

  List<PackagePrice> pricesOf(BookHivePackage package) =>
      prices.where((p) => p.package == package).toList()
        ..sort((a, b) => a.months.compareTo(b.months));

  PackageOrder? pendingOrder(BookHivePackage package) => orders
      .where(
          (o) => o.package == package && o.status == PackageOrderStatus.pending)
      .firstOrNull;

  PackageOrder? runningOrder(BookHivePackage package) =>
      orders.where((o) => o.package == package && o.isRunning()).firstOrNull;

  @override
  List<Object?> get props => [status, prices, orders, errorMessage];
}

class PackagesCubit extends Cubit<PackagesState> {
  final PackageRepository _repository;

  PackagesCubit(this._repository) : super(const PackagesState());

  Future<void> load() async {
    emit(PackagesState(
      status: AsyncStatus.loading,
      prices: state.prices,
      orders: state.orders,
    ));
    try {
      final prices = await _repository.fetchPrices();
      final orders = await _repository.fetchOrders();
      if (isClosed) return;
      emit(PackagesState(
        status: AsyncStatus.success,
        prices: prices,
        orders: orders,
      ));
    } catch (error) {
      if (isClosed) return;
      emit(PackagesState(
        status: AsyncStatus.failure,
        prices: state.prices,
        orders: state.orders,
        errorMessage: errorMessage(error),
      ));
    }
  }

  /// Forgets the orders of the account that signed out.
  void clear() => emit(PackagesState(prices: state.prices));

  Future<ReturnResult<PackageOrder>> order(PackagePrice price) =>
      _apply(_repository.order(price));

  Future<ReturnResult<PackageOrder>> cancel(PackageOrder order) =>
      _apply(_repository.cancel(order));

  Future<ReturnResult<PackageOrder>> _apply(
    Future<ReturnResult<PackageOrder>> action,
  ) async {
    final result = await action;
    final changed = result.data;
    if (changed != null && !isClosed) {
      emit(PackagesState(
        status: AsyncStatus.success,
        prices: state.prices,
        orders: [
          changed,
          ...state.orders.where((order) => order.id != changed.id),
        ],
      ));
    }
    return result;
  }
}
