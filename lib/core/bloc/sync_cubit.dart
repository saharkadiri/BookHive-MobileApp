import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/return_result.dart';
import '../services/sync_service.dart';
import 'async_status.dart';

class SyncState extends Equatable {
  final AsyncStatus status;
  final DateTime? lastSyncedAt;
  final bool isOnline;
  final ReturnResult<DateTime>? lastResult;

  const SyncState({
    this.status = AsyncStatus.initial,
    this.lastSyncedAt,
    this.isOnline = false,
    this.lastResult,
  });

  SyncState copyWith({
    AsyncStatus? status,
    DateTime? lastSyncedAt,
    bool? isOnline,
    ReturnResult<DateTime>? lastResult,
  }) {
    return SyncState(
      status: status ?? this.status,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      isOnline: isOnline ?? this.isOnline,
      lastResult: lastResult,
    );
  }

  @override
  List<Object?> get props => [status, lastSyncedAt, isOnline, lastResult];
}

/// Cubit managing offline-first synchronization with the Sprint 1 REST backend.
class SyncCubit extends Cubit<SyncState> {
  final SyncService _syncService;

  SyncCubit(this._syncService) : super(const SyncState());

  Future<ReturnResult<DateTime>> syncNow() async {
    emit(state.copyWith(status: AsyncStatus.loading));
    final result = await _syncService.syncNow();
    emit(state.copyWith(
      status: result.success ? AsyncStatus.success : AsyncStatus.failure,
      lastSyncedAt: result.data ?? state.lastSyncedAt,
      isOnline: _syncService.isBackendReachable,
      lastResult: result,
    ));
    return result;
  }
}
