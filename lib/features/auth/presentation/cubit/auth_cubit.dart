import 'dart:async';

import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/auth/domain/auth_user.dart';
import 'package:chronoshifts/features/auth/domain/repositories/auth_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum AuthActionStatus { idle, signingIn, cancelled, error, signingOut }

class AuthState {
  const AuthState({
    this.user,
    this.status = AuthActionStatus.idle,
    this.message,
  });

  final AppAuthUser? user;
  final AuthActionStatus status;
  final String? message;

  bool get isSignedIn => user != null;

  AuthState copyWith({
    AppAuthUser? user,
    bool clearUser = false,
    AuthActionStatus? status,
    String? message,
    bool clearMessage = false,
  }) {
    return AuthState(
      user: clearUser ? null : user ?? this.user,
      status: status ?? this.status,
      message: clearMessage ? null : message ?? this.message,
    );
  }
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repository, this._activeOwner) : super(const AuthState());

  final AuthRepository _repository;
  final ActiveOwner _activeOwner;
  StreamSubscription<AppAuthUser?>? _subscription;

  Future<void> initialize() async {
    await _subscription?.cancel();
    final initial = _repository.currentUser;
    _setUser(initial);
    _subscription = _repository.watchUser().listen(_setUser);
  }

  Future<void> signInWithGoogle() async {
    if (state.status == AuthActionStatus.signingIn) return;
    emit(
      state.copyWith(
        status: AuthActionStatus.signingIn,
        clearMessage: true,
      ),
    );
    try {
      final outcome = await _repository.signInWithGoogle();
      if (outcome == AuthSignInOutcome.cancelled) {
        emit(
          state.copyWith(
            status: AuthActionStatus.cancelled,
            message: 'ยกเลิกการเข้าสู่ระบบแล้ว',
          ),
        );
      } else {
        emit(
          state.copyWith(
            status: AuthActionStatus.idle,
            clearMessage: true,
          ),
        );
      }
    } on Object catch (error) {
      if (kDebugMode) {
        debugPrint(
          '[auth] action=signIn type=${error.runtimeType} '
          'message=Sign-in failed; retry is available.',
        );
      }
      emit(
        state.copyWith(
          status: AuthActionStatus.error,
          message: 'เข้าสู่ระบบไม่สำเร็จ กรุณาตรวจสอบอินเทอร์เน็ตแล้วลองใหม่',
        ),
      );
    }
  }

  Future<void> signOut() async {
    if (state.status == AuthActionStatus.signingOut) return;
    emit(
      state.copyWith(
        status: AuthActionStatus.signingOut,
        clearMessage: true,
      ),
    );
    try {
      await _repository.signOut();
      _setUser(null);
    } on Object {
      emit(
        state.copyWith(
          status: AuthActionStatus.error,
          message: 'ออกจากระบบไม่สำเร็จ กรุณาลองใหม่',
        ),
      );
    }
  }

  void clearFeedback() {
    emit(
      state.copyWith(
        status: AuthActionStatus.idle,
        clearMessage: true,
      ),
    );
  }

  void _setUser(AppAuthUser? user) {
    _activeOwner.setUserId(user?.id);
    emit(AuthState(user: user));
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
