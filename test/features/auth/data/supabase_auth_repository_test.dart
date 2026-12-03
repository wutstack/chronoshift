import 'dart:async';
import 'dart:io';

import 'package:chronoshifts/features/auth/data/auth_identity_cache.dart';
import 'package:chronoshifts/features/auth/data/supabase_auth_repository.dart';
import 'package:chronoshifts/features/auth/domain/auth_session.dart';
import 'package:chronoshifts/features/auth/domain/auth_user.dart';
import 'package:chronoshifts/features/auth/domain/repositories/auth_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _Google extends Mock implements GoogleSignIn {}

class _Account extends Mock implements GoogleSignInAccount {}

class _Authorization extends Mock implements GoogleSignInAuthorizationClient {}

class _Client extends Mock implements SupabaseClient {}

class _Auth extends Mock implements GoTrueClient {}

class _IdentityCache implements AuthIdentityCache {
  AppAuthUser? value;
  int writes = 0;
  int clears = 0;

  @override
  Future<AppAuthUser?> read() async => value;

  @override
  Future<void> write(AppAuthUser user) async {
    value = user;
    writes++;
  }

  @override
  Future<void> clear() async {
    value = null;
    clears++;
  }
}

const _appUser = AppAuthUser(
  id: 'user-a',
  email: 'a@example.com',
  displayName: 'A',
);

const _supabaseUser = User(
  id: 'user-a',
  appMetadata: {},
  userMetadata: {'full_name': 'A'},
  aud: 'authenticated',
  email: 'a@example.com',
  createdAt: '2026-09-15T00:00:00Z',
);

Session _session() => Session(
  accessToken: 'session-token',
  tokenType: 'bearer',
  user: _supabaseUser,
);

void main() {
  late _Google google;
  late _Account account;
  late _Authorization authorization;
  late _Client client;
  late _Auth auth;
  late _IdentityCache identityCache;
  late SupabaseAuthRepository repository;
  late List<String> logs;
  late DebugPrintCallback originalDebugPrint;

  setUp(() {
    originalDebugPrint = debugPrint;
    logs = [];
    debugPrint = (message, {wrapWidth}) {
      if (message != null) logs.add(message);
    };
    google = _Google();
    account = _Account();
    authorization = _Authorization();
    client = _Client();
    auth = _Auth();
    identityCache = _IdentityCache();
    when(() => client.auth).thenReturn(auth);
    when(() => auth.currentSession).thenReturn(null);
    when(() => auth.currentUser).thenReturn(null);
    when(
      () => google.initialize(serverClientId: 'test-web-client'),
    ).thenAnswer((_) async {});
    when(() => google.authenticate()).thenAnswer((_) async => account);
    when(() => account.authentication).thenReturn(
      const GoogleSignInAuthentication(idToken: 'test-id-token'),
    );
    when(() => account.authorizationClient).thenReturn(authorization);
    when(
      () => authorization.authorizationForScopes(any()),
    ).thenAnswer((_) async => null);
    when(
      () => auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: 'test-id-token',
      ),
    ).thenAnswer(
      (_) async => AuthResponse(
        session: Session(
          accessToken: 'test-session-token',
          tokenType: 'bearer',
          user: const User(
            id: 'user-a',
            appMetadata: {},
            userMetadata: {},
            aud: 'authenticated',
            createdAt: '2026-09-15T00:00:00Z',
          ),
        ),
      ),
    );
    repository = SupabaseAuthRepository(
      client: client,
      googleSignIn: google,
      identityCache: identityCache,
      googleWebClientId: 'test-web-client',
    );
  });

  tearDown(() {
    debugPrint = originalDebugPrint;
  });

  test(
    'valid Google ID token signs in without cached Google API authorization',
    () async {
      expect(await repository.signInWithGoogle(), AuthSignInOutcome.success);
      verify(
        () => auth.signInWithIdToken(
          provider: OAuthProvider.google,
          idToken: 'test-id-token',
        ),
      ).called(1);
      verifyNever(() => account.authorizationClient);
      expect(logs.join(), contains('session=established'));
      expect(logs.join(), isNot(contains('test-id-token')));
      expect(logs.join(), isNot(contains('test-session-token')));
    },
  );

  for (final token in <String?>[null, '']) {
    test('missing ID token ($token) never reaches Supabase', () async {
      when(() => account.authentication).thenReturn(
        GoogleSignInAuthentication(idToken: token),
      );
      await expectLater(
        repository.signInWithGoogle(),
        throwsA(
          isA<AuthException>().having(
            (e) => e.code,
            'code',
            'missing_id_token',
          ),
        ),
      );
      verifyZeroInteractions(auth);
      expect(logs.join(), contains('stage=googleIdToken'));
      expect(logs.join(), contains('code=missing_id_token'));
    });
  }

  for (final code in [
    GoogleSignInExceptionCode.canceled,
    GoogleSignInExceptionCode.interrupted,
  ]) {
    test('$code returns cancelled without exchanging tokens', () async {
      when(() => google.authenticate()).thenThrow(
        GoogleSignInException(
          code: code,
          description: 'sensitive-provider-payload',
        ),
      );
      expect(await repository.signInWithGoogle(), AuthSignInOutcome.cancelled);
      verifyZeroInteractions(auth);
      expect(logs.join(), contains('code=${code.name}'));
      expect(logs.join(), isNot(contains('sensitive-provider-payload')));
    });
  }

  test(
    'initialization error is diagnosed and initialization can retry',
    () async {
      const error = GoogleSignInException(
        code: GoogleSignInExceptionCode.clientConfigurationError,
        description: 'secret.apps.googleusercontent.com',
      );
      when(
        () => google.initialize(serverClientId: 'test-web-client'),
      ).thenThrow(error);
      await expectLater(repository.signInWithGoogle(), throwsA(same(error)));
      expect(logs.join(), contains('stage=googleInitialize'));
      expect(logs.join(), isNot(contains('secret.apps.googleusercontent.com')));
      verifyZeroInteractions(auth);
      when(
        () => google.initialize(serverClientId: 'test-web-client'),
      ).thenAnswer((_) async {});
      expect(await repository.signInWithGoogle(), AuthSignInOutcome.success);
    },
  );

  test(
    'Supabase rejection is rethrown with safe audience diagnostics',
    () async {
      const error = AuthException(
        'Unacceptable audience in id_token: secret-client-id',
        code: 'invalid request',
      );
      when(
        () => auth.signInWithIdToken(
          provider: OAuthProvider.google,
          idToken: 'test-id-token',
        ),
      ).thenThrow(error);
      await expectLater(repository.signInWithGoogle(), throwsA(same(error)));
      expect(logs.join(), contains('type=AuthException code=invalid request'));
      expect(logs.join(), contains('audience rejected'));
      expect(logs.join(), isNot(contains('secret-client-id')));
      expect(logs.join(), isNot(contains('session=established')));
    },
  );

  test('response without a session never reports success', () async {
    when(
      () => auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: 'test-id-token',
      ),
    ).thenAnswer((_) async => AuthResponse());
    await expectLater(
      repository.signInWithGoogle(),
      throwsA(
        isA<AuthException>().having((e) => e.code, 'code', 'missing_session'),
      ),
    );
    expect(logs.join(), isNot(contains('session=established')));
  });

  test('unexpected errors are diagnosed without their payload', () async {
    final error = StateError('private-token-and-email');
    when(() => google.authenticate()).thenThrow(error);
    await expectLater(repository.signInWithGoogle(), throwsA(same(error)));
    expect(logs.join(), contains('code=unexpected'));
    expect(logs.join(), isNot(contains('private-token-and-email')));
  });

  test('missing Web client ID fails before native Google calls', () async {
    repository = SupabaseAuthRepository(
      client: client,
      googleSignIn: google,
      identityCache: identityCache,
      // Keep the test independent of any developer's dart-defines.
      // ignore: avoid_redundant_argument_values
      googleWebClientId: '',
    );
    await expectLater(
      repository.signInWithGoogle(),
      throwsA(
        isA<AuthException>().having(
          (e) => e.code,
          'code',
          'missing_google_configuration',
        ),
      ),
    );
    verifyZeroInteractions(google);
  });

  test(
    'restore uses cached identity when Supabase session is unavailable',
    () async {
      identityCache.value = _appUser;

      final session = await repository.restoreSession();

      expect(session.status, AppAuthSessionStatus.offline);
      expect(session.user?.id, 'user-a');
      expect(identityCache.clears, 0);
    },
  );

  test(
    'successful refresh verifies session and refreshes cached identity',
    () async {
      identityCache.value = _appUser;
      when(() => auth.currentSession).thenReturn(_session());
      when(
        () => auth.refreshSession(),
      ).thenAnswer((_) async => AuthResponse(session: _session()));
      await repository.restoreSession();

      final session = await repository.refreshSession();

      expect(session.status, AppAuthSessionStatus.authenticated);
      expect(session.user?.id, 'user-a');
      expect(identityCache.value?.id, 'user-a');
      expect(identityCache.clears, 0);
    },
  );

  test('socket failure during refresh keeps cached User offline', () async {
    identityCache.value = _appUser;
    when(() => auth.currentSession).thenReturn(_session());
    when(
      () => auth.refreshSession(),
    ).thenThrow(const SocketException('offline'));
    await repository.restoreSession();

    final session = await repository.refreshSession();

    expect(session.status, AppAuthSessionStatus.offline);
    expect(session.user?.id, 'user-a');
    expect(identityCache.clears, 0);
  });

  test('timeout during refresh keeps cached User offline', () async {
    identityCache.value = _appUser;
    when(() => auth.currentSession).thenReturn(_session());
    when(
      () => auth.refreshSession(),
    ).thenThrow(TimeoutException('temporary timeout'));
    await repository.restoreSession();

    final session = await repository.refreshSession();

    expect(session.status, AppAuthSessionStatus.offline);
    expect(session.user?.id, 'user-a');
    expect(identityCache.clears, 0);
  });

  test('transient Supabase 503 does not revoke the cached User', () async {
    identityCache.value = _appUser;
    when(() => auth.currentSession).thenReturn(_session());
    when(() => auth.refreshSession()).thenThrow(
      const AuthApiException(
        'service unavailable',
        statusCode: '503',
        code: 'unexpected_failure',
      ),
    );
    await repository.restoreSession();

    final session = await repository.refreshSession();

    expect(session.status, AppAuthSessionStatus.offline);
    expect(session.user?.id, 'user-a');
    expect(identityCache.value?.id, 'user-a');
    expect(identityCache.clears, 0);
    verifyNever(() => auth.signOut());
  });

  test(
    'confirmed Auth rejection revokes local access and clears identity cache',
    () async {
      identityCache.value = _appUser;
      when(() => auth.currentSession).thenReturn(_session());
      when(
        () => auth.refreshSession(),
      ).thenThrow(
        const AuthException(
          'Invalid refresh token',
          code: 'refresh_token_not_found',
        ),
      );
      when(() => auth.signOut()).thenAnswer((_) async {});
      await repository.restoreSession();

      final session = await repository.refreshSession();

      expect(session.status, AppAuthSessionStatus.revoked);
      expect(session.user, isNull);
      expect(identityCache.value, isNull);
      verify(() => auth.signOut()).called(1);
    },
  );

  for (final code in ['session_expired', 'user_banned']) {
    test('confirmed $code refresh rejection revokes local access', () async {
      identityCache.value = _appUser;
      when(() => auth.currentSession).thenReturn(_session());
      when(
        () => auth.refreshSession(),
      ).thenThrow(AuthException('refresh rejected', code: code));
      when(() => auth.signOut()).thenAnswer((_) async {});
      await repository.restoreSession();

      final session = await repository.refreshSession();

      expect(session.status, AppAuthSessionStatus.revoked);
      expect(session.user, isNull);
      expect(identityCache.value, isNull);
      verify(() => auth.signOut()).called(1);
    });
  }

  test('Supabase signedOut event is exposed as confirmed revoke', () async {
    identityCache.value = _appUser;
    final changes = StreamController<AuthState>();
    addTearDown(changes.close);
    when(() => auth.onAuthStateChange).thenAnswer((_) => changes.stream);
    final first = repository.watchSession().first;

    changes.add(const AuthState(AuthChangeEvent.signedOut, null));

    final session = await first;
    expect(session.status, AppAuthSessionStatus.revoked);
    expect(identityCache.value, isNull);
  });

  test(
    'replayed initialSession is not a session change, so startup waits for '
    'refresh before treating the cached session as verified',
    () async {
      final changes = StreamController<AuthState>();
      when(() => auth.onAuthStateChange).thenAnswer((_) => changes.stream);
      final sessions = repository.watchSession().toList();

      changes
        ..add(AuthState(AuthChangeEvent.initialSession, _session()))
        ..add(AuthState(AuthChangeEvent.tokenRefreshed, _session()));
      await changes.close();

      final statuses = (await sessions).map((session) => session.status);
      expect(statuses, [AppAuthSessionStatus.authenticated]);
    },
  );

  test(
    'transient refresh failure on the SDK stream does not end session '
    'watching or leak an unhandled error',
    () async {
      identityCache.value = _appUser;
      final changes = StreamController<AuthState>();
      when(() => auth.onAuthStateChange).thenAnswer((_) => changes.stream);
      final sessions = repository.watchSession().toList();

      changes
        ..addError(AuthRetryableFetchException(message: 'offline'))
        ..add(const AuthState(AuthChangeEvent.signedOut, null));
      await changes.close();

      final statuses = (await sessions).map((session) => session.status);
      expect(statuses, [AppAuthSessionStatus.revoked]);
      expect(logs.join('\n'), isNot(contains('offline')));
    },
  );

  group('deleteAccount', () {
    late int rpcCalls;
    late Exception? rpcError;

    SupabaseAuthRepository deleting() => SupabaseAuthRepository(
      client: client,
      googleSignIn: google,
      identityCache: identityCache,
      googleWebClientId: 'test-web-client',
      deleteMyAccount: () async {
        rpcCalls++;
        final error = rpcError;
        if (error != null) throw error;
      },
    );

    setUp(() {
      rpcCalls = 0;
      rpcError = null;
      identityCache.value = _appUser;
      when(() => auth.currentSession).thenReturn(_session());
      when(() => auth.signOut()).thenAnswer((_) async {});
      when(() => google.signOut()).thenAnswer((_) async {});
    });

    test('server confirms → clears the local session and identity', () async {
      final repository = deleting();
      await repository.signInWithGoogle();

      await repository.deleteAccount();

      expect(rpcCalls, 1);
      verify(() => auth.signOut()).called(1);
      verify(() => google.signOut()).called(1);
      expect(identityCache.value, isNull);
    });

    test('server rejects → session and identity stay untouched', () async {
      rpcError = const PostgrestException(message: 'boom', code: '500');
      final repository = deleting();

      await expectLater(
        repository.deleteAccount(),
        throwsA(isA<PostgrestException>()),
      );

      verifyNever(() => auth.signOut());
      expect(identityCache.value?.id, 'user-a');
      expect(logs.join('\n'), isNot(contains('boom')));
    });

    test('network failure → session and identity stay untouched', () async {
      rpcError = const SocketException('offline');
      final repository = deleting();

      await expectLater(
        repository.deleteAccount(),
        throwsA(isA<SocketException>()),
      );

      verifyNever(() => auth.signOut());
      expect(identityCache.clears, 0);
    });

    test('local cleanup failure after the server deleted the account still '
        'reports success', () async {
      when(() => auth.signOut()).thenThrow(const AuthException('gone'));
      when(() => google.signOut()).thenThrow(Exception('google'));
      final repository = deleting();
      await repository.signInWithGoogle();

      await repository.deleteAccount();

      expect(rpcCalls, 1);
      expect(identityCache.value, isNull);
    });

    test('Guest-only builds have no account to delete', () async {
      await expectLater(
        const GuestOnlyAuthRepository().deleteAccount(),
        throwsA(isA<StateError>()),
      );
    });
  });
}
