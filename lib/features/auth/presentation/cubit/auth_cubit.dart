import 'dart:async';

import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/auth/domain/auth_session.dart';
import 'package:chronoshifts/features/auth/domain/auth_user.dart';
import 'package:chronoshifts/features/auth/domain/repositories/auth_repository.dart';
import 'package:chronoshifts/features/auth/domain/repositories/guest_claim_decision_store.dart';
import 'package:chronoshifts/features/auth/domain/repositories/guest_data_claim_repository.dart';
import 'package:chronoshifts/features/auth/domain/repositories/local_account_data_repository.dart';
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
  deletingAccount,
}

class AuthState {
  const AuthState({
    this.user,
    this.status = AuthActionStatus.idle,
    this.sessionStatus = AppAuthSessionStatus.signedOut,
    this.message,
    this.guestData,
    this.guestDecisionPending = false,
  });

  final AppAuthUser? user;
  final AuthActionStatus status;
  final AppAuthSessionStatus sessionStatus;
  final String? message;
  final GuestDataSummary? guestData;
  final bool guestDecisionPending;

  bool get isSignedIn => user != null;
  bool get isOffline =>
      user != null && sessionStatus == AppAuthSessionStatus.offline;
  bool get hasPendingGuestData => guestData?.hasData ?? false;
  bool get needsGuestDecision => user != null && guestDecisionPending;
  bool get isDeletingAccount => status == AuthActionStatus.deletingAccount;

  /// ลบบัญชีได้เมื่อ session ยืนยันกับ server แล้วเท่านั้น
  /// ออฟไลน์ลบไม่ได้ เพราะจะไม่รู้ว่าบัญชีบน cloud หายจริงหรือยัง
  bool get canDeleteAccount =>
      user != null &&
      !needsGuestDecision &&
      sessionStatus == AppAuthSessionStatus.authenticated &&
      switch (status) {
        AuthActionStatus.idle ||
        AuthActionStatus.error ||
        AuthActionStatus.cancelled => true,
        _ => false,
      };

  AuthState copyWith({
    AppAuthUser? user,
    bool clearUser = false,
    AuthActionStatus? status,
    AppAuthSessionStatus? sessionStatus,
    String? message,
    bool clearMessage = false,
    GuestDataSummary? guestData,
    bool clearGuestData = false,
    bool? guestDecisionPending,
  }) {
    return AuthState(
      user: clearUser ? null : user ?? this.user,
      status: status ?? this.status,
      sessionStatus: sessionStatus ?? this.sessionStatus,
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
    this._guestClaimDecisions, {
    this._localAccountData,
    this._waitForSyncIdle,
  }) : super(const AuthState());

  final AuthRepository _repository;
  final ActiveOwner _activeOwner;
  final GuestDataClaimRepository _guestDataClaims;
  final GuestClaimDecisionStore _guestClaimDecisions;

  /// `null` = build นี้ลบบัญชีไม่ได้ ห้ามลบบน server ถ้าล้างในเครื่องไม่ได้
  final LocalAccountDataRepository? _localAccountData;

  /// รอซิงก์รอบที่วิ่งอยู่ให้จบ จะได้ไม่มีอะไรเขียนข้อมูลของบัญชีระหว่างลบ
  final Future<void> Function()? _waitForSyncIdle;
  StreamSubscription<AppAuthSession>? _subscription;
  bool _awaitingInteractiveSignIn = false;
  bool _explicitSignOutInProgress = false;
  bool _deletingAccount = false;

  /// ลบบัญชีเสร็จแล้ว session event ที่ตามมาทีหลังห้ามเปลี่ยนเป็นเซสชันหมดอายุ
  bool _ignoreRevokeAfterDeletion = false;
  String? _pendingResolutionUserId;
  int _identityRevision = 0;

  Future<void> initialize() async {
    await _subscription?.cancel();
    final initial = await _repository.restoreSession();
    switch (initial.status) {
      case AppAuthSessionStatus.authenticated:
        final user = initial.user;
        if (user == null) {
          _setSignedOut();
        } else {
          await _beginGuestDecision(
            user,
            sessionStatus: AppAuthSessionStatus.authenticated,
          );
        }
      case AppAuthSessionStatus.offline:
        final user = initial.user;
        if (user == null) {
          _setSignedOut();
        } else {
          await _beginGuestDecision(
            user,
            sessionStatus: AppAuthSessionStatus.offline,
          );
        }
      case AppAuthSessionStatus.revoked:
        _setRevoked();
      case AppAuthSessionStatus.signedOut:
        _setSignedOut();
    }
    _subscription = _repository.watchSession().listen(
      (session) => unawaited(_handleSession(session)),
    );
  }

  Future<void> refreshSession() async {
    if (state.status == AuthActionStatus.signingIn ||
        state.status == AuthActionStatus.signingOut ||
        state.status == AuthActionStatus.claiming ||
        state.isDeletingAccount ||
        state.needsGuestDecision) {
      return;
    }
    try {
      await _handleSession(await _repository.refreshSession());
    } on Object catch (error) {
      final user = state.user;
      if (user != null) {
        if (kDebugMode) {
          debugPrint(
            '[auth] action=refresh type=${error.runtimeType} '
            'message=Refresh unavailable; local User remains active.',
          );
        }
        _activateEstablishedUser(user, AppAuthSessionStatus.offline);
      }
    }
  }

  Future<void> signInWithGoogle() async {
    if (state.status == AuthActionStatus.signingIn ||
        state.status == AuthActionStatus.checkingGuestData ||
        state.status == AuthActionStatus.claiming ||
        state.isDeletingAccount ||
        state.needsGuestDecision) {
      return;
    }
    _ignoreRevokeAfterDeletion = false;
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
        final currentSession = _repository.currentSession;
        if (state.user == null && currentSession.user != null) {
          await _handleSession(currentSession);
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
    await _beginGuestDecision(user, sessionStatus: state.sessionStatus);
  }

  Future<void> declineGuestData() async {
    final user = state.user;
    final guestData = state.guestData;
    if (user == null || !state.needsGuestDecision || guestData == null) return;
    if (state.status == AuthActionStatus.claiming ||
        state.status == AuthActionStatus.checkingGuestData) {
      return;
    }
    final revision = _identityRevision;
    try {
      await _guestClaimDecisions.saveDeclinedFingerprint(
        user.id,
        guestData.fingerprint,
      );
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
          '[auth] action=declineGuestData type=${error.runtimeType} '
          'message=Decision persistence failed; Guest remains active.',
        );
      }
      _activeOwner.setUserId(null);
      emit(
        state.copyWith(
          status: AuthActionStatus.error,
          message: 'บันทึกการตัดสินใจไม่สำเร็จ กรุณาลองใหม่',
          guestDecisionPending: true,
        ),
      );
    }
  }

  Future<void> signOut() async {
    if (state.status == AuthActionStatus.signingOut ||
        state.status == AuthActionStatus.claiming ||
        state.isDeletingAccount) {
      return;
    }
    _identityRevision++;
    _explicitSignOutInProgress = true;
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
    } finally {
      _explicitSignOutInProgress = false;
    }
  }

  /// ลบบัญชีที่เข้าสู่ระบบอยู่ ทั้งบน cloud และแถวของบัญชีนี้บนเครื่อง
  ///
  /// ลำดับ: หยุดซิงก์ → ลบบน server → ลบแถวบนเครื่อง → กลับเป็น Guest
  /// server ไม่ยืนยัน = ไม่แตะทั้งข้อมูลและ session ผู้ใช้ลองใหม่ได้
  Future<void> deleteAccount() async {
    final user = state.user;
    final localData = _localAccountData;
    if (user == null || !state.canDeleteAccount) return;
    if (localData == null) {
      emit(
        state.copyWith(
          status: AuthActionStatus.error,
          message: 'ลบบัญชีในเวอร์ชันนี้ไม่ได้',
        ),
      );
      return;
    }

    _deletingAccount = true;
    // auto-sync หยุดเมื่อเห็นสถานะนี้ จึงไม่มีรอบใหม่เริ่มระหว่างรอ
    emit(
      state.copyWith(
        status: AuthActionStatus.deletingAccount,
        clearMessage: true,
      ),
    );
    try {
      await _waitForSyncIdle?.call();
      await _repository.deleteAccount();
    } on Object catch (error) {
      _deletingAccount = false;
      if (kDebugMode) {
        debugPrint(
          '[auth] action=deleteAccount type=${error.runtimeType} '
          'message=Server did not confirm; local data and session kept.',
        );
      }
      emit(
        state.copyWith(
          status: AuthActionStatus.error,
          message:
              // WORD JOINER กันคำว่าตรวจสอบหักกลางคำในช่องแคบ
              'ลบบัญชีไม่สำเร็จ บัญชีและข้อมูลยังอยู่ครบ '
              'กรุณาตรวจ\u2060สอบอินเทอร์เน็ตแล้วลองอีกครั้ง',
        ),
      );
      return;
    }

    _ignoreRevokeAfterDeletion = true;
    var localDataCleared = true;
    try {
      await localData.deleteAllOf(user.id);
    } on Object catch (error) {
      // บัญชีหายจาก server แล้ว ต้องกลับเป็น Guest ต่อ แถวที่ค้างเป็นของ
      // User ที่ไม่มีอยู่จริง Guest และบัญชีอื่นมองไม่เห็น
      localDataCleared = false;
      if (kDebugMode) {
        debugPrint(
          '[auth] action=deleteLocalAccountData type=${error.runtimeType} '
          'message=Account deleted; some local rows remain orphaned.',
        );
      }
    }
    _deletingAccount = false;
    _awaitingInteractiveSignIn = false;
    _identityRevision++;
    _pendingResolutionUserId = null;
    _activeOwner.setUserId(null);
    emit(
      AuthState(
        message: localDataCleared
            ? 'ลบบัญชีแล้ว ตอนนี้ใช้แอปแบบ Guest'
            : 'ลบบัญชีแล้ว แต่ล้างข้อมูลของบัญชีนี้บนเครื่องได้ไม่ครบ '
                  'ข้อมูลที่ค้างจะไม่แสดงให้ใครเห็น',
      ),
    );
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

  Future<void> _handleSession(AppAuthSession session) async {
    // ระหว่างลบบัญชี ผลสุดท้ายกำหนดโดย deleteAccount เท่านั้น
    if (_deletingAccount) return;
    if (session.status == AppAuthSessionStatus.revoked &&
        _ignoreRevokeAfterDeletion &&
        state.user == null) {
      return;
    }
    if (session.user != null) _ignoreRevokeAfterDeletion = false;
    switch (session.status) {
      case AppAuthSessionStatus.signedOut:
        _awaitingInteractiveSignIn = false;
        _setSignedOut();
      case AppAuthSessionStatus.revoked:
        _awaitingInteractiveSignIn = false;
        if (_explicitSignOutInProgress) {
          _setSignedOut();
        } else {
          _setRevoked();
        }
      case AppAuthSessionStatus.offline:
        final user = session.user ?? state.user;
        if (user != null) {
          _awaitingInteractiveSignIn = false;
          _activateEstablishedUser(user, AppAuthSessionStatus.offline);
        }
      case AppAuthSessionStatus.authenticated:
        final user = session.user;
        if (user == null) return;
        if (_pendingResolutionUserId == user.id) return;
        if (!_awaitingInteractiveSignIn) {
          _activateEstablishedUser(user, AppAuthSessionStatus.authenticated);
          return;
        }
        _awaitingInteractiveSignIn = false;
        await _beginGuestDecision(
          user,
          sessionStatus: AppAuthSessionStatus.authenticated,
        );
    }
  }

  Future<void> _beginGuestDecision(
    AppAuthUser user, {
    required AppAuthSessionStatus sessionStatus,
  }) async {
    final revision = ++_identityRevision;
    _pendingResolutionUserId = user.id;
    _activeOwner.setUserId(null);
    emit(
      AuthState(
        user: user,
        status: AuthActionStatus.checkingGuestData,
        sessionStatus: sessionStatus,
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
        final declinedFingerprint = await _guestClaimDecisions
            .readDeclinedFingerprint(user.id);
        if (revision != _identityRevision ||
            _pendingResolutionUserId != user.id) {
          return;
        }
        if (guestData.fingerprint.isNotEmpty &&
            declinedFingerprint == guestData.fingerprint) {
          _activateEstablishedUser(user, sessionStatus);
          return;
        }
        emit(
          AuthState(
            user: user,
            status: AuthActionStatus.claimPending,
            sessionStatus: sessionStatus,
            guestData: guestData,
            guestDecisionPending: true,
          ),
        );
        return;
      }

      _activateEstablishedUser(user, sessionStatus);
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
          sessionStatus: sessionStatus,
          message: 'ตรวจสอบข้อมูล Guest ไม่สำเร็จ กรุณาลองใหม่',
          guestDecisionPending: true,
        ),
      );
    }
  }

  void _activateEstablishedUser(
    AppAuthUser user,
    AppAuthSessionStatus sessionStatus,
  ) {
    _identityRevision++;
    _pendingResolutionUserId = null;
    _activeOwner.setUserId(user.id);
    emit(
      AuthState(
        user: user,
        sessionStatus: sessionStatus,
        message: sessionStatus == AppAuthSessionStatus.offline
            ? 'ออฟไลน์อยู่ ข้อมูลในเครื่องของบัญชีนี้ยังใช้งานได้'
            : null,
      ),
    );
  }

  void _setRevoked() {
    _identityRevision++;
    _pendingResolutionUserId = null;
    _activeOwner.setUserId(null);
    emit(
      const AuthState(
        sessionStatus: AppAuthSessionStatus.revoked,
        message: 'เซสชันของบัญชีนี้สิ้นสุดแล้ว กรุณาเข้าสู่ระบบอีกครั้ง '
            'เพื่อเข้าถึงข้อมูลของบัญชีนี้',
      ),
    );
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
