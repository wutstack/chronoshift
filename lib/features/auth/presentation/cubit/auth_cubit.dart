import 'dart:async';

import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/auth/domain/auth_user.dart';
import 'package:chronoshifts/features/auth/domain/repositories/auth_repository.dart';
import 'package:chronoshifts/features/auth/domain/repositories/guest_data_claim_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum AuthActionStatus {
  idle,
  signingIn,
  cancelled,
  error,
  checkingGuestData,
  claimPending,
  claiming,
  signingOut,
}

class AuthState {
  const AuthState({
    this.user,
    this.status = AuthActionStatus.idle,
    this.message,
    this.guestData,
    this.guestDecisionPending = false,
  });

  final AppAuthUser? user;
  final AuthActionStatus status;
  final String? message;
  final GuestDataSummary? guestData;
  final bool guestDecisionPending;

  bool get isSignedIn => user != null;
  bool get hasPendingGuestData => guestData?.hasData ?? false;
  bool get needsGuestDecision => user != null && guestDecisionPending;

  AuthState copyWith({
    AppAuthUser? user,
    bool clearUser = false,
    AuthActionStatus? status,
    String? message,
    bool clearMessage = false,
    GuestDataSummary? guestData,
    bool clearGuestData = false,
    bool? guestDecisionPending,
  }) {
    return AuthState(
      user: clearUser ? null : user ?? this.user,
      status: status ?? this.status,
      message: clearMessage ? null : message ?? this.message,
      guestData: clearGuestData ? null : guestData ?? this.guestData,
      guestDecisionPending: guestDecisionPending ?? this.guestDecisionPending,
    );
  }
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(
    this._repository,
    this._activeOwner,
    this._guestDataClaims,
  ) : super(const AuthState());

  final AuthRepository _repository;
  final ActiveOwner _activeOwner;
  final GuestDataClaimRepository _guestDataClaims;
  StreamSubscription<AppAuthUser?>? _subscription;
  bool _awaitingInteractiveSignIn = false;
  String? _pendingResolutionUserId;
  int _identityRevision = 0;

  Future<void> initialize() async {
    await _subscription?.cancel();
    final initial = _repository.currentUser;
    if (initial == null) {
      _setSignedOut();
    } else {
      await _beginGuestDecision(initial);
    }
    _subscription = _repository.watchUser().listen(
      (user) => unawaited(_handleAuthUser(user)),
    );
  }

  Future<void> signInWithGoogle() async {
    if (state.status == AuthActionStatus.signingIn ||
        state.status == AuthActionStatus.checkingGuestData ||
        state.status == AuthActionStatus.claiming ||
        state.needsGuestDecision) {
      return;
    }
    _awaitingInteractiveSignIn = true;
    _pendingResolutionUserId = null;
    emit(
      state.copyWith(
        status: AuthActionStatus.signingIn,
        clearMessage: true,
      ),
    );
    try {
      final outcome = await _repository.signInWithGoogle();
      if (outcome == AuthSignInOutcome.cancelled) {
        _awaitingInteractiveSignIn = false;
        emit(
          state.copyWith(
            status: AuthActionStatus.cancelled,
            message: 'ยกเลิกการเข้าสู่ระบบแล้ว',
          ),
        );
      } else {
        final currentUser = _repository.currentUser;
        if (state.user == null && currentUser != null) {
          await _handleAuthUser(currentUser);
        } else if (state.user != null &&
            state.status == AuthActionStatus.signingIn) {
          emit(
            state.copyWith(
              status: AuthActionStatus.idle,
              clearMessage: true,
            ),
          );
        }
      }
    } on Object catch (error) {
      _awaitingInteractiveSignIn = false;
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

  Future<void> claimGuestData() async {
    final user = state.user;
    if (user == null || !state.hasPendingGuestData) return;
    if (state.status == AuthActionStatus.claiming) return;
    final revision = _identityRevision;

    emit(
      state.copyWith(
        status: AuthActionStatus.claiming,
        clearMessage: true,
      ),
    );
    try {
      await _guestDataClaims.claimAll(user.id);
      if (revision != _identityRevision || state.user?.id != user.id) return;
      _pendingResolutionUserId = null;
      _identityRevision++;
      _activeOwner.setUserId(user.id);
      emit(
        state.copyWith(
          status: AuthActionStatus.idle,
          clearMessage: true,
          clearGuestData: true,
          guestDecisionPending: false,
        ),
      );
    } on Object catch (error) {
      if (revision != _identityRevision || state.user?.id != user.id) return;
      if (kDebugMode) {
        debugPrint(
          '[auth] action=claimGuestData type=${error.runtimeType} '
          'message=Claim failed; Guest dataset remains active.',
        );
      }
      emit(
        state.copyWith(
          status: AuthActionStatus.error,
          message:
              'เชื่อมข้อมูล Guest ไม่สำเร็จ ข้อมูลยังไม่ถูกย้าย กรุณาลองใหม่',
        ),
      );
    }
  }

  Future<void> retryGuestDataInspection() async {
    final user = state.user;
    if (user == null ||
        !state.needsGuestDecision ||
        state.hasPendingGuestData ||
        state.status == AuthActionStatus.checkingGuestData) {
      return;
    }
    await _beginGuestDecision(user);
  }

  void declineGuestData() {
    final user = state.user;
    if (user == null || !state.needsGuestDecision) return;
    if (state.status == AuthActionStatus.claiming ||
        state.status == AuthActionStatus.checkingGuestData) {
      return;
    }
    _pendingResolutionUserId = null;
    _identityRevision++;
    _activeOwner.setUserId(user.id);
    emit(
      state.copyWith(
        status: AuthActionStatus.idle,
        clearMessage: true,
        clearGuestData: true,
        guestDecisionPending: false,
      ),
    );
  }

  Future<void> signOut() async {
    if (state.status == AuthActionStatus.signingOut ||
        state.status == AuthActionStatus.claiming) {
      return;
    }
    _identityRevision++;
    emit(
      state.copyWith(
        status: AuthActionStatus.signingOut,
        clearMessage: true,
      ),
    );
    try {
      await _repository.signOut();
      _awaitingInteractiveSignIn = false;
      _pendingResolutionUserId = null;
      _setSignedOut();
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
        status: state.needsGuestDecision && state.hasPendingGuestData
            ? AuthActionStatus.claimPending
            : AuthActionStatus.idle,
        clearMessage: true,
      ),
    );
  }

  Future<void> _handleAuthUser(AppAuthUser? user) async {
    if (user == null) {
      _awaitingInteractiveSignIn = false;
      _setSignedOut();
      return;
    }

    if (_pendingResolutionUserId == user.id) {
      return;
    }

    if (!_awaitingInteractiveSignIn) {
      _identityRevision++;
      _activeOwner.setUserId(user.id);
      emit(AuthState(user: user));
      return;
    }

    _awaitingInteractiveSignIn = false;
    await _beginGuestDecision(user);
  }

  Future<void> _beginGuestDecision(AppAuthUser user) async {
    final revision = ++_identityRevision;
    _pendingResolutionUserId = user.id;
    _activeOwner.setUserId(null);
    emit(
      AuthState(
        user: user,
        status: AuthActionStatus.checkingGuestData,
        guestDecisionPending: true,
      ),
    );
    try {
      final guestData = await _guestDataClaims.inspectGuestData();
      if (revision != _identityRevision ||
          _pendingResolutionUserId != user.id) {
        return;
      }
      if (guestData.hasData) {
        emit(
          AuthState(
            user: user,
            status: AuthActionStatus.claimPending,
            guestData: guestData,
            guestDecisionPending: true,
          ),
        );
        return;
      }

      _pendingResolutionUserId = null;
      _identityRevision++;
      _activeOwner.setUserId(user.id);
      emit(AuthState(user: user));
    } on Object catch (error) {
      if (revision != _identityRevision ||
          _pendingResolutionUserId != user.id) {
        return;
      }
      _activeOwner.setUserId(null);
      if (kDebugMode) {
        debugPrint(
          '[auth] action=inspectGuestData type=${error.runtimeType} '
          'message=Inspection failed; Guest dataset remains active.',
        );
      }
      emit(
        AuthState(
          user: user,
          status: AuthActionStatus.error,
          message: 'ตรวจสอบข้อมูล Guest ไม่สำเร็จ กรุณาลองใหม่',
          guestDecisionPending: true,
        ),
      );
    }
  }

  void _setSignedOut() {
    _identityRevision++;
    _pendingResolutionUserId = null;
    _activeOwner.setUserId(null);
    emit(const AuthState());
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
