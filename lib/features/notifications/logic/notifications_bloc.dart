import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/bloc/async_status.dart';
import '../../../core/models/notification_model.dart';
import '../../../core/models/return_result.dart';
import '../data/notification_repository.dart';

sealed class NotificationsEvent extends Equatable {
  const NotificationsEvent();
  @override
  List<Object?> get props => [];
}

final class NotificationsLoadRequested extends NotificationsEvent {
  const NotificationsLoadRequested();
}

final class NotificationMarkedRead extends NotificationsEvent {
  final String notificationId;
  const NotificationMarkedRead(this.notificationId);
  @override
  List<Object?> get props => [notificationId];
}

final class NotificationsAllMarkedRead extends NotificationsEvent {
  const NotificationsAllMarkedRead();
}

final class NotificationTestPushRequested extends NotificationsEvent {
  final String userId;
  const NotificationTestPushRequested({this.userId = 'u_lina'});
  @override
  List<Object?> get props => [userId];
}

class NotificationsState extends Equatable {
  final AsyncStatus status;
  final List<NotificationModel> items;
  final String? errorMessage;
  final ReturnResult<List<NotificationModel>>? lastResult;

  const NotificationsState({
    this.status = AsyncStatus.initial,
    this.items = const [],
    this.errorMessage,
    this.lastResult,
  });

  int get unreadCount => items.where((n) => !n.isRead).length;

  List<NotificationModel> byGroup(String group) =>
      items.where((n) => n.groupLabel == group).toList();

  NotificationsState copyWith({
    AsyncStatus? status,
    List<NotificationModel>? items,
    String? errorMessage,
    ReturnResult<List<NotificationModel>>? lastResult,
  }) {
    return NotificationsState(
      status: status ?? this.status,
      items: items ?? this.items,
      errorMessage: errorMessage,
      lastResult: lastResult,
    );
  }

  @override
  List<Object?> get props => [status, items, errorMessage, lastResult];
}

class NotificationsBloc
    extends Bloc<NotificationsEvent, NotificationsState> {
  final NotificationRepository _repository;

  NotificationsBloc(this._repository) : super(const NotificationsState()) {
    on<NotificationsLoadRequested>(_onLoad);
    on<NotificationMarkedRead>(_onMarkRead);
    on<NotificationsAllMarkedRead>(_onMarkAllRead);
    on<NotificationTestPushRequested>(_onTestPush);
  }

  Future<void> _onLoad(
    NotificationsLoadRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    emit(state.copyWith(status: AsyncStatus.loading));
    try {
      final list = await _repository.fetchNotifications();
      emit(state.copyWith(status: AsyncStatus.success, items: list));
    } catch (e) {
      emit(state.copyWith(
        status: AsyncStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onMarkRead(
    NotificationMarkedRead event,
    Emitter<NotificationsState> emit,
  ) async {
    final updated = await _repository.markAsRead(event.notificationId);
    emit(state.copyWith(items: updated));
  }

  Future<void> _onMarkAllRead(
    NotificationsAllMarkedRead event,
    Emitter<NotificationsState> emit,
  ) async {
    final updated = await _repository.markAllAsRead();
    emit(state.copyWith(items: updated));
  }

  Future<void> _onTestPush(
    NotificationTestPushRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    emit(state.copyWith(status: AsyncStatus.loading));
    final res = await _repository.triggerTestPush(event.userId);
    emit(state.copyWith(
      status: res.success ? AsyncStatus.success : AsyncStatus.failure,
      items: res.data ?? state.items,
      lastResult: res,
    ));
  }
}
