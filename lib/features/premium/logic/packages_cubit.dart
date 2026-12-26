import 'dart:async';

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
  final bool isKnown;

  const PackagesState({
    this.status = AsyncStatus.initial,
    this.prices = const [],
    this.orders = const [],
    this.errorMessage,
    this.isKnown = false,
  });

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

  DateTime? activeUntil(BookHivePackage package) {
    var until = runningOrder(package)?.endsAt;
    if (until == null) return null;
    for (final order in orders) {
      final end = order.endsAt;
      if (order.package == package &&
          order.status == PackageOrderStatus.active &&
          end != null &&
          end.isAfter(until!)) {
        until = end;
      }
    }
    return until;
  }

  DateTime? get nextChange {
    final now = DateTime.now();
    final coming = [
      for (final order in orders)
        if (order.status == PackageOrderStatus.active)
          for (final at in [order.startsAt, order.endsAt])
            if (at != null && at.isAfter(now)) at,
    ]..sort();
    return coming.firstOrNull;
  }

  @override
  List<Object?> get props => [status, prices, orders, errorMessage, isKnown];
}

class PackagesCubit extends Cubit<PackagesState> {
  final PackageRepository _repository;

  Timer? _change;
  int _request = 0;

  PackagesCubit(this._repository) : super(const PackagesState());

  Future<void> load() async {
    final request = ++_request;
    _change?.cancel();
    emit(PackagesState(
      status: AsyncStatus.loading,
      prices: state.prices,
      orders: state.orders,
      isKnown: state.isKnown,
    ));
    try {
      final prices = await _repository.fetchPrices();
      final orders = await _repository.fetchOrders();
      if (isClosed || request != _request) return;
      emit(PackagesState(
        status: AsyncStatus.success,
        prices: prices,
        orders: orders,
        isKnown: true,
      ));
      _waitForNextChange();
    } catch (error) {
      if (isClosed || request != _request) return;
      emit(PackagesState(
        status: AsyncStatus.failure,
        prices: state.prices,
        orders: state.orders,
        errorMessage: errorMessage(error),
      ));
    }
  }

  void _waitForNextChange() {
    final next = state.nextChange;
    if (next == null) return;
    final wait = next.difference(DateTime.now()) + const Duration(seconds: 1);
    _change = Timer(wait, load);
  }

  void clear() {
    _request++;
    _change?.cancel();
    emit(PackagesState(prices: state.prices));
  }

  @override
  Future<void> close() {
    _change?.cancel();
    return super.close();
  }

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
        isKnown: state.isKnown,
      ));
    }
    return result;
  }
}
