class GuestDataSummary {
  const GuestDataSummary({
    required this.projects,
    required this.tasks,
    required this.events,
    required this.subscriptions,
    this.fingerprint = '',
  });

  final int projects;
  final int tasks;
  final int events;
  final int subscriptions;
  final String fingerprint;

  int get total => projects + tasks + events + subscriptions;
  bool get hasData => total > 0;
}

abstract interface class GuestDataClaimRepository {
  Future<GuestDataSummary> inspectGuestData();
  Future<void> claimAll(String userId);
}
