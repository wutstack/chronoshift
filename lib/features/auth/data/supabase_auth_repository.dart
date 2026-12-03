import 'dart:async';
import 'dart:io';

import 'package:chronoshifts/features/auth/data/auth_config.dart';
import 'package:chronoshifts/features/auth/data/auth_diagnostics.dart';
import 'package:chronoshifts/features/auth/data/auth_identity_cache.dart';
import 'package:chronoshifts/features/auth/domain/auth_session.dart';
import 'package:chronoshifts/features/auth/domain/auth_user.dart';
import 'package:chronoshifts/features/auth/domain/repositories/auth_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository({
    SupabaseClient? client,
    GoogleSignIn? googleSignIn,
    AuthIdentityCache? identityCache,
    Future<void> Function()? deleteMyAccount,
    this.googleWebClientId = AuthConfig.googleWebClientId,
  }) : _client = client ?? Supabase.instance.client,
       _googleSignIn = googleSignIn ?? GoogleSignIn.instance,
       _identityCache = identityCache ?? SharedPreferencesAuthIdentityCache(),
       _deleteMyAccountOverride = deleteMyAccount;

  final SupabaseClient _client;
  final GoogleSignIn _googleSignIn;
  final AuthIdentityCache _identityCache;

  /// เทสต์แทนการเรียก RPC ได้ เพราะ builder ของ Postgrest จำลองยาก
  final Future<void> Function()? _deleteMyAccountOverride;
  final String googleWebClientId;
  bool _googleInitialized = false;
  AppAuthUser? _lastKnownUser;

  @override
  AppAuthSession get currentSession {
    final sdkUser = _mapUser(
      _client.auth.currentSession?.user ?? _client.auth.currentUser,
    );
    if (sdkUser != null) return AppAuthSession.authenticated(sdkUser);
    final cached = _lastKnownUser;
    return cached == null
        ? const AppAuthSession.signedOut()
        : AppAuthSession.offline(cached);
  }

  @override
  Future<AppAuthSession> restoreSession() async {
    _lastKnownUser = await _identityCache.read();
    final sdkUser = _mapUser(
      _client.auth.currentSession?.user ?? _client.auth.currentUser,
    );
    if (sdkUser != null) {
      await _remember(sdkUser);
      return AppAuthSession.authenticated(sdkUser);
    }
    final cached = _lastKnownUser;
    return cached == null
        ? const AppAuthSession.signedOut()
        : AppAuthSession.offline(cached);
  }

  @override
  Stream<AppAuthSession> watchSession() async* {
    // A failed background refresh while offline arrives as an error event.
    // Unhandled, it would end this await-for and the app would stop hearing
    // auth changes until restart. Network errors never change identity.
    final events = _client.auth.onAuthStateChange.handleError(
      (Object error) => logAuthFailure('sessionStream', error),
    );
    await for (final state in events) {
      // onAuthStateChange replays initialSession to late subscribers. It
      // repeats what restoreSession() already returned and is not verified,
      // so reporting it would start sync before refreshSession() runs.
      if (state.event == AuthChangeEvent.initialSession) continue;
      if (state.event == AuthChangeEvent.signedOut) {
        await _forgetUser();
        yield const AppAuthSession.revoked();
        continue;
      }

      final user = _mapUser(state.session?.user);
      if (user != null) {
        await _remember(user);
        yield AppAuthSession.authenticated(user);
      }
    }
  }

  @override
  Future<AppAuthSession> refreshSession() async {
    final fallback = _lastKnownUser ?? currentSession.user;
    if (_client.auth.currentSession == null) {
      return fallback == null
          ? const AppAuthSession.signedOut()
          : AppAuthSession.offline(fallback);
    }

    try {
      final response = await _client.auth.refreshSession();
      final user = _mapUser(response.session?.user);
      if (user == null) {
        await _forgetUser();
        await _clearLocalSession();
        return const AppAuthSession.revoked();
      }
      await _remember(user);
      return AppAuthSession.authenticated(user);
    } on AuthRetryableFetchException {
      return fallback == null
          ? const AppAuthSession.signedOut()
          : AppAuthSession.offline(fallback);
    } on SocketException {
      return fallback == null
          ? const AppAuthSession.signedOut()
          : AppAuthSession.offline(fallback);
    } on TimeoutException {
      return fallback == null
          ? const AppAuthSession.signedOut()
          : AppAuthSession.offline(fallback);
    } on AuthException catch (error) {
      if (!_isConfirmedSessionRejection(error)) {
        return fallback == null
            ? const AppAuthSession.signedOut()
            : AppAuthSession.offline(fallback);
      }
      await _forgetUser();
      await _clearLocalSession();
      return const AppAuthSession.revoked();
    } on Object {
      return fallback == null
          ? const AppAuthSession.signedOut()
          : AppAuthSession.offline(fallback);
    }
  }

  @override
  Future<AuthSignInOutcome> signInWithGoogle() async {
    var stage = 'configuration';
    try {
      if (googleWebClientId.isEmpty) {
        throw const AuthException(
          'Google Web client ID is missing.',
          code: 'missing_google_configuration',
        );
      }
      stage = 'googleInitialize';
      if (!_googleInitialized) {
        await _googleSignIn.initialize(serverClientId: googleWebClientId);
        _googleInitialized = true;
      }
      stage = 'googleAuthenticate';
      final account = await _googleSignIn.authenticate();
      stage = 'googleIdToken';
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AuthException(
          'Google did not return an ID token.',
          code: 'missing_id_token',
        );
      }

      // Google 7.x separates identity from Google API authorization. This app
      // needs only identity; let Supabase verify the native ID token directly.
      // See docs/troubleshooting/google-sign-in-token-exchange.md.
      stage = 'supabaseExchange';
      if (kDebugMode) {
        debugPrint(
          '[auth] stage=$stage idToken=present '
          'accessToken=not_requested (identity-only flow)',
        );
      }
      final response = await _client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
      );
      final user = _mapUser(response.session?.user ?? response.user);
      if (response.session == null || user == null) {
        throw const AuthException(
          'Supabase returned no session.',
          code: 'missing_session',
        );
      }
      await _remember(user);
      if (kDebugMode) {
        debugPrint('[auth] stage=supabaseExchange session=established');
      }
      return AuthSignInOutcome.success;
    } on GoogleSignInException catch (error) {
      logAuthFailure(stage, error);
      if (error.code == GoogleSignInExceptionCode.canceled ||
          error.code == GoogleSignInExceptionCode.interrupted) {
        return AuthSignInOutcome.cancelled;
      }
      rethrow;
    } on Object catch (error) {
      logAuthFailure(stage, error);
      rethrow;
    }
  }

  @override
  Future<void> signOut() async {
    // Keep the Supabase session (the app's identity source of truth) intact if
    // provider cleanup fails, so a reported sign-out failure cannot silently
    // switch the local dataset to Guest.
    if (_googleInitialized) {
      await _googleSignIn.signOut();
    }
    await _client.auth.signOut();
    await _forgetUser();
  }

  @override
  Future<void> deleteAccount() async {
    try {
      // ลบ auth.users ของผู้เรียก แถวข้อมูลบน cloud หายตามด้วย cascade
      await (_deleteMyAccountOverride?.call() ??
          _client.rpc<void>('delete_my_account'));
    } on Object catch (error) {
      logAuthFailure('deleteAccount', error);
      rethrow;
    }
    // บัญชีหายจาก server แล้ว ห้ามโยน error หลังจากนี้ ไม่งั้นผู้เรียกจะคิดว่า
    // ยังลบไม่สำเร็จแล้วเก็บข้อมูลของบัญชีที่ไม่มีอยู่จริงไว้ต่อ
    await _forgetUser();
    if (_googleInitialized) {
      try {
        // ให้ครั้งหน้าที่เข้าสู่ระบบได้เลือกบัญชี Google ใหม่
        await _googleSignIn.signOut();
      } on Object {
        // ไม่กระทบสิ่งที่ลบไปแล้ว
      }
    }
    // ล้าง session บนเครื่อง การ sign out ฝั่ง server จะล้มเพราะ User ไม่มีแล้ว
    await _clearLocalSession();
  }

  Future<void> _remember(AppAuthUser user) async {
    _lastKnownUser = user;
    await _identityCache.write(user);
  }

  Future<void> _forgetUser() async {
    _lastKnownUser = null;
    await _identityCache.clear();
  }

  bool _isConfirmedSessionRejection(AuthException error) {
    return switch (error.code) {
      'refresh_token_not_found' ||
      'refresh_token_already_used' ||
      'session_not_found' ||
      'session_expired' ||
      'user_not_found' ||
      'user_banned' => true,
      _ => false,
    };
  }

  Future<void> _clearLocalSession() async {
    try {
      await _client.auth.signOut();
    } on Object {
      // The app-level identity has already been invalidated. A failed cleanup
      // must not restore access to that User's local dataset.
    }
  }

  AppAuthUser? _mapUser(User? user) {
    if (user == null) return null;
    final metadata = user.userMetadata ?? const <String, dynamic>{};
    final name = metadata['full_name'] ?? metadata['name'];
    final avatar = metadata['avatar_url'] ?? metadata['picture'];
    return AppAuthUser(
      id: user.id,
      email: user.email ?? '',
      displayName: name is String ? name : null,
      avatarUrl: avatar is String ? avatar : null,
    );
  }
}

class GuestOnlyAuthRepository implements AuthRepository {
  const GuestOnlyAuthRepository();

  @override
  AppAuthSession get currentSession => const AppAuthSession.signedOut();

  @override
  Future<AppAuthSession> restoreSession() async =>
      const AppAuthSession.signedOut();

  @override
  Stream<AppAuthSession> watchSession() =>
      Stream<AppAuthSession>.value(const AppAuthSession.signedOut());

  @override
  Future<AppAuthSession> refreshSession() async =>
      const AppAuthSession.signedOut();

  @override
  Future<AuthSignInOutcome> signInWithGoogle() =>
      Future<AuthSignInOutcome>.error(
        const AuthException(
          'Auth is not configured for this build. Supply SUPABASE_URL, '
          'SUPABASE_PUBLISHABLE_KEY (or SUPABASE_ANON_KEY) and '
          'GOOGLE_WEB_CLIENT_ID.',
        ),
      );

  @override
  Future<void> signOut() async {}

  @override
  Future<void> deleteAccount() => Future<void>.error(
    StateError('Guest-only builds have no account to delete.'),
  );
}
