import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/features/auth/domain/repositories/guest_data_claim_repository.dart';
import 'package:drift/drift.dart';

class DriftGuestDataClaimRepository implements GuestDataClaimRepository {
  DriftGuestDataClaimRepository(this._db);

  final AppDatabase _db;

  @override
  Future<GuestDataSummary> inspectGuestData() async {
    Future<List<String>> guestIds(
      TableInfo<Table, Object?> table,
      String prefix,
    ) async {
      final query = _db.customSelect(
        'SELECT id FROM ${table.actualTableName} '
        'WHERE user_id IS NULL ORDER BY id',
        readsFrom: {table},
      );
      final rows = await query.get();
      return rows.map((row) => '$prefix:${row.read<String>('id')}').toList();
    }

    final projectIds = await guestIds(_db.projects, 'project');
    final taskIds = await guestIds(_db.tasks, 'task');
    final eventIds = await guestIds(_db.events, 'event');
    final subscriptionIds = await guestIds(_db.subscriptions, 'subscription');
    final identities = [
      ...projectIds,
      ...taskIds,
      ...eventIds,
      ...subscriptionIds,
    ];

    return GuestDataSummary(
      projects: projectIds.length,
      tasks: taskIds.length,
      events: eventIds.length,
      subscriptions: subscriptionIds.length,
      fingerprint: _fingerprint(identities),
    );
  }

  String _fingerprint(List<String> identities) => identities.join('\n');

  @override
  Future<void> claimAll(String userId) async {
    if (userId.trim().isEmpty) {
      throw ArgumentError.value(userId, 'userId', 'must not be empty');
    }

    await _db.transaction(() async {
      await (_db.update(_db.projects)..where((row) => row.userId.isNull()))
          .write(ProjectsCompanion(userId: Value(userId)));
      await (_db.update(_db.tasks)..where((row) => row.userId.isNull())).write(
        TasksCompanion(userId: Value(userId)),
      );
      await (_db.update(_db.events)..where((row) => row.userId.isNull())).write(
        EventsCompanion(userId: Value(userId)),
      );
      await (_db.update(_db.subscriptions)..where((row) => row.userId.isNull()))
          .write(SubscriptionsCompanion(userId: Value(userId)));
    });
  }
}
