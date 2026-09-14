import 'package:chronoshifts/features/auth/data/supabase_auth_repository.dart';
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

void main() {
  late _Google google;
  late _Account account;
  late _Authorization authorization;
  late _Client client;
  late _Auth auth;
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
    when(() => client.auth).thenReturn(auth);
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
}
