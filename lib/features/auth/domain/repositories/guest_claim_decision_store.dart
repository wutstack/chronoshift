abstract interface class GuestClaimDecisionStore {
  Future<String?> readDeclinedFingerprint(String userId);

  Future<void> saveDeclinedFingerprint(String userId, String fingerprint);
}
