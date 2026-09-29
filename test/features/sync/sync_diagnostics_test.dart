import 'package:chronoshifts/features/sync/data/sync_diagnostics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late DebugPrintCallback original;
  late List<String> logs;

  setUp(() {
    original = debugPrint;
    logs = [];
    debugPrint = (message, {wrapWidth}) {
      if (message != null) logs.add(message);
    };
  });

  tearDown(() {
    debugPrint = original;
  });

  test(
    'Postgrest diagnostics identify missing migration without raw details',
    () {
    logSyncFailure(
      'syncNow',
      const PostgrestException(
        message: 'relation projects does not exist secret@example.com',
        code: '42P01',
        details: 'sensitive payload',
      ),
    );

    expect(logs.single, contains('[sync] stage=syncNow'));
    expect(logs.single, contains('code=42P01'));
    expect(logs.single, contains('check deployed migrations'));
    expect(logs.single, isNot(contains('secret@example.com')));
      expect(logs.single, isNot(contains('sensitive payload')));
    },
  );

  test('unknown diagnostics withhold raw exception text', () {
    logSyncFailure('syncNow', Exception('token=secret-value'));

    expect(logs.single, contains('code=unexpected'));
    expect(logs.single, contains('details withheld'));
    expect(logs.single, isNot(contains('secret-value')));
  });
}
