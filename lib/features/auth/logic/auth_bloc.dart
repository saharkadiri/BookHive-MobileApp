import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/bloc/async_status.dart';
import '../../../core/models/return_result.dart';
import '../../../core/models/user_model.dart';
import '../data/auth_repository.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

final class AuthCheckRequested extends AuthEvent {
  const AuthCheckRequested();
}

final class AuthLoginSubmitted extends AuthEvent {
  final String email;
  final String password;
  const AuthLoginSubmitted({required this.email, required this.password});
  @override
  List<Object?> get props => [email, password];
}

final class AuthSignUpSubmitted extends AuthEvent {
  final String fullName;
  final String email;
  final String phone;
  final String password;
  const AuthSignUpSubmitted({
    required this.fullName,
    required this.email,
    required this.phone,
    required this.password,
  });
  @override
  List<Object?> get props => [fullName, email, phone, password];
}

final class AuthResendConfirmationRequested extends AuthEvent {
  final String email;
  const AuthResendConfirmationRequested({required this.email});
  @override
  List<Object?> get props => [email];
}

final class AuthProfileUpdated extends AuthEvent {
  final UserModel user;
  const AuthProfileUpdated(this.user);
  @override
  List<Object?> get props => [user];
}

final class AuthAvatarUploadRequested extends AuthEvent {
  final Uint8List bytes;
  final String extension;
  final String contentType;

  const AuthAvatarUploadRequested({
    required this.bytes,
    required this.extension,
    required this.contentType,
  });

  @override
  List<Object?> get props => [bytes, extension, contentType];
}

final class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

class AuthState extends Equatable {
  final AsyncStatus status;
  final UserModel? user;
  final String? errorMessage;
  final ReturnResult<UserModel>? lastResult;

  const AuthState({
    this.status = AsyncStatus.initial,
    this.user,
    this.errorMessage,
    this.lastResult,
  });

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    AsyncStatus? status,
    UserModel? user,
    bool clearUser = false,
    String? errorMessage,
    ReturnResult<UserModel>? lastResult,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      errorMessage: errorMessage,
      lastResult: lastResult,
    );
  }

  @override
  List<Object?> get props => [status, user, errorMessage, lastResult];
}

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _authRepository;

  AuthBloc(this._authRepository) : super(const AuthState()) {
    on<AuthCheckRequested>(_onCheck);
    on<AuthLoginSubmitted>(_onLogin);
    on<AuthSignUpSubmitted>(_onSignUp);
    on<AuthResendConfirmationRequested>(_onResendConfirmation);
    on<AuthProfileUpdated>(_onProfileUpdate);
    on<AuthAvatarUploadRequested>(_onAvatarUpload);
    on<AuthLogoutRequested>(_onLogout);
  }

  Future<void> _onCheck(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AsyncStatus.loading));
    try {
      final user = await _authRepository.restoreSession();
      emit(state.copyWith(
        status: AsyncStatus.success,
        user: user,
        clearUser: user == null,
      ));
    } on Exception catch (error) {
      emit(state.copyWith(
        status: AsyncStatus.failure,
        clearUser: true,
        errorMessage: error.toString(),
      ));
    }
  }

  Future<void> _onLogin(
    AuthLoginSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AsyncStatus.loading));
    final result = await _authRepository.login(
      email: event.email,
      password: event.password,
    );
    if (result.success && result.data != null) {
      emit(state.copyWith(
        status: AsyncStatus.success,
        user: result.data,
        lastResult: result,
      ));
    } else {
      emit(state.copyWith(
        status: AsyncStatus.failure,
        errorMessage: result.message,
        lastResult: result,
      ));
    }
  }

  Future<void> _onSignUp(
    AuthSignUpSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AsyncStatus.loading));
    final result = await _authRepository.signUp(
      fullName: event.fullName,
      email: event.email,
      phone: event.phone,
      password: event.password,
    );
    if (result.success) {
      emit(state.copyWith(
        status: AsyncStatus.success,
        user: result.data,
        clearUser: result.data == null,
        lastResult: result,
      ));
    } else {
      emit(state.copyWith(
        status: AsyncStatus.failure,
        errorMessage: result.message,
        lastResult: result,
      ));
    }
  }

  Future<void> _onResendConfirmation(
    AuthResendConfirmationRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AsyncStatus.loading));
    final result = await _authRepository.resendSignupConfirmation(
      email: event.email,
    );
    emit(state.copyWith(
      status: result.success ? AsyncStatus.success : AsyncStatus.failure,
      errorMessage: result.success ? null : result.message,
      lastResult: result,
    ));
  }

  Future<void> _onProfileUpdate(
    AuthProfileUpdated event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AsyncStatus.loading));
    final result = await _authRepository.updateProfile(event.user);
    emit(state.copyWith(
      status: result.success ? AsyncStatus.success : AsyncStatus.failure,
      user: result.data ?? state.user,
      errorMessage: result.success ? null : result.message,
      lastResult: result,
    ));
  }

  Future<void> _onAvatarUpload(
    AuthAvatarUploadRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AsyncStatus.loading));
    final result = await _authRepository.uploadAvatar(
      bytes: event.bytes,
      extension: event.extension,
      contentType: event.contentType,
    );
    emit(state.copyWith(
      status: result.success ? AsyncStatus.success : AsyncStatus.failure,
      user: result.data ?? state.user,
      errorMessage: result.success ? null : result.message,
      lastResult: result,
    ));
  }

  Future<void> _onLogout(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _authRepository.logout();
    emit(const AuthState(status: AsyncStatus.success));
  }
}
