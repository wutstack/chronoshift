import 'dart:async';

import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/auth/domain/auth_session.dart';
import 'package:chronoshifts/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:chronoshifts/features/sync/domain/sync_write_notifier.dart';
import 'package:chronoshifts/features/sync/presentation/sync_cubit.dart';

class AutoSyncCoordinator {
  AutoSyncCoordinator(
    this._auth,
    this._activeOwner,
    this._sync,
    this._writes, {
    this.debounceDuration = const Duration(seconds: 3),
  });

  final AuthCubit _auth;
  final ActiveOwner _activeOwner;
  final SyncCubit _sync;
  final SyncWriteNotifier _writes;
  final Duration debounceDuration;

  StreamSubscription<AuthState>? _authSubscription;
  StreamSubscription<String?>? _ownerSubscription;
  StreamSubscription<String?>? _writeSubscription;
  Timer? _debounce;
  String? _enabledUserId;
  bool _running = false;
  bool _queued = false;
  int _generation = 0;

  void start({bool syncCurrentSession = true}) {
    if (_authSubscription != null) return;
    _authSubscription = _auth.stream.listen(_handleAuth);
    _ownerSubscription = _activeOwner.changes.listen(_handleOwner);
    _writeSubscription = _writes.writes.listen(_handleWrite);
    if (syncCurrentSession) _handleAuth(_auth.state);
  }

  void onResume() => _requestSync();

  void _handleAuth(AuthState state) {
    final user = state.user;
    final canSync =
        user != null &&
        !state.needsGuestDecision &&
        state.status == AuthActionStatus.idle &&
        state.sessionStatus == AppAuthSessionStatus.authenticated &&
        _activeOwner.userId == user.id;
    if (!canSync) {
      _disable();
      return;
    }
    if (_enabledUserId == user.id) return;
    _enabledUserId = user.id;
    _generation++;
    _requestSync();
  }

  void _handleOwner(String? userId) {
    if (userId != _enabledUserId) _disable();
  }

  void _handleWrite(String? userId) {
    if (userId == null || userId != _enabledUserId) return;
    _debounce?.cancel();
    _debounce = Timer(debounceDuration, _requestSync);
  }

  void _disable() {
    _enabledUserId = null;
    _generation++;
    _queued = false;
    _debounce?.cancel();
    _debounce = null;
  }

  void _requestSync() {
    final userId = _enabledUserId;
    if (userId == null || _activeOwner.userId != userId) return;
    _debounce?.cancel();
    _debounce = null;
    if (_running) {
      _queued = true;
      return;
    }
    unawaited(_run(userId, _generation));
  }

  Future<void> _run(String userId, int generation) async {
    _running = true;
    try {
      await _sync.syncNow();
    } finally {
      _running = false;
      if (_queued &&
          generation == _generation &&
          _enabledUserId == userId &&
          _activeOwner.userId == userId) {
        _queued = false;
        _requestSync();
      } else {
        _queued = false;
      }
    }
  }

  Future<void> close() async {
    _disable();
    await _authSubscription?.cancel();
    await _ownerSubscription?.cancel();
    await _writeSubscription?.cancel();
  }
}
