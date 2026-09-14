import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Emit normalized messages only: SDK descriptions can contain tokens, email,
/// client IDs or entire HTTP payloads. Unknown text is deliberately withheld.
void logAuthFailure(String stage, Object error) {
  if (!kDebugMode) return;
  var code = 'unexpected';
  var message = 'Unexpected authentication failure (details withheld).';
  if (error is GoogleSignInException) {
    code = error.code.name;
    message = switch (error.code) {
      GoogleSignInExceptionCode.canceled => 'Google sign-in cancelled.',
      GoogleSignInExceptionCode.interrupted => 'Google sign-in interrupted.',
      GoogleSignInExceptionCode.clientConfigurationError =>
        'Check Android package, signing SHA and Web serverClientId.',
      GoogleSignInExceptionCode.providerConfigurationError =>
        'Google provider is unavailable or misconfigured.',
      GoogleSignInExceptionCode.uiUnavailable => 'Google UI is unavailable.',
      GoogleSignInExceptionCode.userMismatch => 'Google account mismatch.',
      GoogleSignInExceptionCode.unknownError =>
        'Google SDK failure (details withheld).',
    };
  } else if (error is AuthException) {
    const safeCodes = {
      'missing_id_token',
      'missing_access_token',
      'missing_session',
      'missing_google_configuration',
      'provider_disabled',
      'validation_failed',
      'bad_jwt',
      'invalid_credentials',
      'unexpected_failure',
      'over_request_rate_limit',
      'request_timeout',
      'invalid request',
      'invalid nonce',
      'server_error',
    };
    code = safeCodes.contains(error.code) ? error.code! : 'unclassified';
    final text = error.message.toLowerCase();
    message = switch (code) {
      'missing_id_token' => 'Google returned no ID token.',
      'missing_access_token' => 'A required Google access token is missing.',
      'missing_session' => 'Supabase returned no authenticated session.',
      'missing_google_configuration' => 'Web serverClientId is not configured.',
      _ when text.contains('audience') =>
        'ID token audience rejected; check Supabase Google client IDs.',
      _ when text.contains('nonce') => 'ID token nonce verification failed.',
      _ when text.contains('access token') || text.contains('access_token') =>
        'Supabase rejected the Google access-token requirement.',
      _ when text.contains('bad id token') => 'Supabase rejected the ID token.',
      _ when code == 'provider_disabled' =>
        'Supabase Google provider disabled.',
      _ => 'Supabase authentication failed (details withheld).',
    };
  }
  debugPrint(
    '[auth] stage=$stage type=${error.runtimeType} '
    'code=$code message=$message',
  );
}
