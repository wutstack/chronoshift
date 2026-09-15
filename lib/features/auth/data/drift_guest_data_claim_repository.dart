import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/features/auth/domain/repositories/guest_data_claim_repository.dart';
import 'package:drift/drift.dart';

class DriftGuestDataClaimRepository implements GuestDataClaimRepository {
  DriftGuestDataClaimRepository(this._db);

  final AppDatabase _db;

  @override
  Future<GuestDataSummary> inspectGuestData() async {
    Future<int> countGuests(TableInfo<Table, Object?> table) async {
      final query = _db.customSelect(
        'SELECT COUNT(*) AS count FROM ${table.actualTableName} '
        'WHERE user_id IS NULL',
        readsFrom: {table},
      );
      final row = await query.getSingle();
      return row.read<int>('count');
    }

    return GuestDataSummary(
      projects: await countGuests(_db.projects),
      tasks: await countGuests(_db.tasks),
      events: await countGuests(_db.events),
      subscriptions: await countGuests(_db.subscriptions),
    );
  }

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
