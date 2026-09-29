import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Debug-only sync diagnostics. Do not print request payloads, auth headers,
/// tokens, user identifiers, or raw provider details.
void logSyncFailure(String stage, Object error) {
  if (!kDebugMode) return;

  var code = 'unexpected';
  var message = 'Unexpected sync failure (details withheld).';

  if (error is PostgrestException) {
    code = error.code ?? 'postgrest';
    final text = error.message.toLowerCase();
    message = switch (code) {
      '42P01' => 'Remote sync table is missing; check deployed migrations.',
      '42703' => 'Remote sync column is missing; check deployed migrations.',
      '42501' => 'Remote row access was denied; check RLS and active session.',
      '23503' => 'Remote row violates a foreign-key constraint.',
      '23505' => 'Remote row violates a unique constraint.',
      '23514' => 'Remote row violates a check constraint.',
      _ when text.contains('row-level security') || text.contains('rls') =>
        'Remote row access was denied; check RLS and active session.',
      _ => 'Supabase database request failed (details withheld).',
    };
  } else if (error is SocketException) {
    code = 'network';
    message = 'Network connection failed.';
  } else if (error is TimeoutException) {
    code = 'timeout';
    message = 'Network request timed out.';
  }

  debugPrint(
    '[sync] stage=$stage type=${error.runtimeType} '
    'code=$code message=$message',
  );
}
