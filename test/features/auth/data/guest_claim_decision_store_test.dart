import 'package:chronoshifts/features/auth/data/guest_claim_decision_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('persists declined Guest fingerprint per User', () async {
    final store = SharedPreferencesGuestClaimDecisionStore();

    await store.saveDeclinedFingerprint('user-a', 'guest-v1');
    await store.saveDeclinedFingerprint('user-b', 'guest-v2');

    expect(await store.readDeclinedFingerprint('user-a'), 'guest-v1');
    expect(await store.readDeclinedFingerprint('user-b'), 'guest-v2');
  });

  test('new store instance restores persisted decline decision', () async {
    final first = SharedPreferencesGuestClaimDecisionStore();
    await first.saveDeclinedFingerprint('user-a', 'guest-v1');

    final restored = SharedPreferencesGuestClaimDecisionStore();

    expect(await restored.readDeclinedFingerprint('user-a'), 'guest-v1');
  });

  test('rejects empty User id and fingerprint', () async {
    final store = SharedPreferencesGuestClaimDecisionStore();

    await expectLater(
      store.saveDeclinedFingerprint('', 'guest-v1'),
      throwsArgumentError,
    );
    await expectLater(
      store.saveDeclinedFingerprint('user-a', ''),
      throwsArgumentError,
    );
  });
}
