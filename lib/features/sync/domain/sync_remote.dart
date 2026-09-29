enum SyncTable { projects }

class SyncProject {
  const SyncProject({
    required this.id,
    required this.userId,
    required this.name,
    required this.color,
    required this.createdAt,
    required this.updatedAt,
    this.startDate,
    this.endDate,
    this.deletedAt,
    this.serverUpdatedAt,
  });

  final String id;
  final String userId;
  final String name;
  final String color;
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final DateTime? serverUpdatedAt;

  SyncProject copyWith({DateTime? serverUpdatedAt}) => SyncProject(
    id: id,
    userId: userId,
    name: name,
    color: color,
    startDate: startDate,
    endDate: endDate,
    createdAt: createdAt,
    updatedAt: updatedAt,
    deletedAt: deletedAt,
    serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
  );
}

class SyncPushOutcome {
  const SyncPushOutcome.accepted(this.id) : reason = null;
  const SyncPushOutcome.rejected(this.id, this.reason);

  final String id;
  final String? reason;
  bool get isAccepted => reason == null;
}

class SyncPullPage {
  const SyncPullPage({
    required this.projects,
    required this.hasMore,
    this.nextCursor,
  });

  final List<SyncProject> projects;
  final DateTime? nextCursor;
  final bool hasMore;
}

class DisabledSyncRemote implements SyncRemote {
  const DisabledSyncRemote();

  @override
  Future<List<SyncPushOutcome>> push(
    SyncTable table,
    List<SyncProject> rows,
  ) async {
    throw StateError('Sync unavailable');
  }

  @override
  Future<SyncPullPage> pullSince(SyncTable table, DateTime? cursor) async {
    throw StateError('Sync unavailable');
  }
}

abstract interface class SyncRemote {
  Future<List<SyncPushOutcome>> push(
    SyncTable table,
    List<SyncProject> rows,
  );

  Future<SyncPullPage> pullSince(
    SyncTable table,
    DateTime? cursor,
  );
}
