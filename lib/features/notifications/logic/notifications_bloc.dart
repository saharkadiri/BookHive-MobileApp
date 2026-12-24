import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/bloc/async_status.dart';
import '../../../core/models/notification_model.dart';
import '../../../core/utils/network_errors.dart';
import '../data/notification_repository.dart';

sealed class NotificationsEvent extends Equatable {
  const NotificationsEvent();
  @override
  List<Object?> get props => [];
}

final class NotificationsLoadRequested extends NotificationsEvent {
  /// Also asks the server for new reading reminders.
  final bool withReminders;
  const NotificationsLoadRequested({this.withReminders = false});
  @override
  List<Object?> get props => [withReminders];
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

final class NotificationRemoved extends NotificationsEvent {
  final String notificationId;
  const NotificationRemoved(this.notificationId);
  @override
  List<Object?> get props => [notificationId];
}

class NotificationsState extends Equatable {
  final AsyncStatus status;
  final List<NotificationModel> items;
  final String? errorMessage;

  const NotificationsState({
    this.status = AsyncStatus.initial,
    this.items = const [],
    this.errorMessage,
  });

  int get unreadCount => items.where((n) => !n.isRead).length;

  @override
  List<Object?> get props => [status, items, errorMessage];
}

class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  final NotificationRepository _repository;

  NotificationsBloc(this._repository) : super(const NotificationsState()) {
    on<NotificationsLoadRequested>(_onLoad);
    on<NotificationMarkedRead>(
      (event, emit) => _change(
        emit,
        [
          for (final item in state.items)
            item.id == event.notificationId
                ? item.copyWith(isRead: true)
                : item,
        ],
        () => _repository.markAsRead(event.notificationId),
      ),
    );
    on<NotificationsAllMarkedRead>(
      (event, emit) => _change(
        emit,
        [for (final item in state.items) item.copyWith(isRead: true)],
        _repository.markAllAsRead,
      ),
    );
    on<NotificationRemoved>(
      (event, emit) => _change(
        emit,
        state.items.where((n) => n.id != event.notificationId).toList(),
        () => _repository.removeNotification(event.notificationId),
      ),
    );
  }

  Future<void> _onLoad(
    NotificationsLoadRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    emit(NotificationsState(status: AsyncStatus.loading, items: state.items));
    try {
      if (event.withReminders) await _repository.refreshReadingReminders();
      final items = await _repository.fetchNotifications();
      emit(NotificationsState(status: AsyncStatus.success, items: items));
    } catch (error) {
      emit(NotificationsState(
        status: AsyncStatus.failure,
        items: state.items,
        errorMessage: errorMessage(error),
      ));
    }
  }

  /// Shows [items] at once and puts the old list back if saving fails.
  Future<void> _change(
    Emitter<NotificationsState> emit,
    List<NotificationModel> items,
    Future<void> Function() save,
  ) async {
    final before = state.items;
    emit(NotificationsState(status: AsyncStatus.success, items: items));
    try {
      await save();
    } catch (error) {
      emit(NotificationsState(
        status: AsyncStatus.failure,
        items: before,
        errorMessage: errorMessage(error),
      ));
    }
  }
}
