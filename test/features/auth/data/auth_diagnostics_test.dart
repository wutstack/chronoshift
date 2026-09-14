import 'package:chronoshifts/features/auth/data/auth_diagnostics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('SDK messages, details and unknown codes never reach debug logs', () {
    final original = debugPrint;
    final logs = <String>[];
    debugPrint = (message, {wrapWidth}) {
      if (message != null) logs.add(message);
    };
    addTearDown(() => debugPrint = original);
    const secret =
        'private-token client.apps.googleusercontent.com user@example.com';
    for (final code in GoogleSignInExceptionCode.values) {
      logAuthFailure(
        'googleAuthenticate',
        GoogleSignInException(
          code: code,
          description: secret,
          details: const {'payload': secret},
        ),
      );
    }
    for (final message in [
      secret,
      'nonce mismatch $secret',
      'Bad ID token $secret',
      'missing access_token $secret',
    ]) {
      logAuthFailure('supabaseExchange', AuthException(message, code: secret));
    }
    logAuthFailure(
      'supabaseExchange',
      const AuthException(secret, code: 'provider_disabled'),
    );
    logAuthFailure(
      'supabaseExchange',
      const AuthException(secret, code: 'missing_access_token'),
    );
    expect(logs.join(), isNot(contains(secret)));
    expect(logs.join(), isNot(contains('user@example.com')));
    expect(logs.join(), contains('code=missing_access_token'));
    expect(logs.join(), contains('code=unclassified'));
  });
}
