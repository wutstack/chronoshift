import 'package:chronoshifts/features/auth/data/auth_config.dart';
import 'package:chronoshifts/features/auth/data/auth_diagnostics.dart';
import 'package:chronoshifts/features/auth/domain/auth_user.dart';
import 'package:chronoshifts/features/auth/domain/repositories/auth_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository({
    SupabaseClient? client,
    GoogleSignIn? googleSignIn,
    this.googleWebClientId = AuthConfig.googleWebClientId,
  }) : _client = client ?? Supabase.instance.client,
       _googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  final SupabaseClient _client;
  final GoogleSignIn _googleSignIn;
  final String googleWebClientId;
  bool _googleInitialized = false;

  @override
  AppAuthUser? get currentUser => _mapUser(_client.auth.currentUser);

  @override
  Stream<AppAuthUser?> watchUser() async* {
    yield currentUser;
    yield* _client.auth.onAuthStateChange.map(
      (event) => _mapUser(event.session?.user),
    );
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
      if (response.session == null || response.user == null) {
        throw const AuthException(
          'Supabase returned no session.',
          code: 'missing_session',
        );
      }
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
  AppAuthUser? get currentUser => null;

  @override
  Stream<AppAuthUser?> watchUser() => Stream<AppAuthUser?>.value(null);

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
}
