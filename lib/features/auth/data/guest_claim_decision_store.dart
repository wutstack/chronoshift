import 'package:chronoshifts/features/auth/domain/repositories/guest_claim_decision_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SharedPreferencesGuestClaimDecisionStore
    implements GuestClaimDecisionStore {
  SharedPreferencesGuestClaimDecisionStore({
    Future<SharedPreferences> Function()? loadPreferences,
  }) : _loadPreferences = loadPreferences ?? SharedPreferences.getInstance;

  static const _keyPrefix = 'auth.guest_claim_declined.';

  final Future<SharedPreferences> Function() _loadPreferences;
  Future<SharedPreferences>? _preferences;

  Future<SharedPreferences> get _prefs => _preferences ??= _loadPreferences();

  @override
  Future<String?> readDeclinedFingerprint(String userId) async {
    final normalizedUserId = userId.trim();
    if (normalizedUserId.isEmpty) return null;
    return (await _prefs).getString('$_keyPrefix$normalizedUserId');
  }

  @override
  Future<void> saveDeclinedFingerprint(
    String userId,
    String fingerprint,
  ) async {
    final normalizedUserId = userId.trim();
    final normalizedFingerprint = fingerprint.trim();
    if (normalizedUserId.isEmpty) {
      throw ArgumentError.value(userId, 'userId', 'must not be empty');
    }
    if (normalizedFingerprint.isEmpty) {
      throw ArgumentError.value(
        fingerprint,
        'fingerprint',
        'must not be empty',
      );
    }
    final saved = await (await _prefs).setString(
      '$_keyPrefix$normalizedUserId',
      normalizedFingerprint,
    );
    if (!saved) {
      throw StateError('Failed to persist Guest claim decision.');
    }
  }
}
