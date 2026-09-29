import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/sync/domain/sync_remote.dart';
import 'package:drift/drift.dart';

class ProjectSyncResult {
  const ProjectSyncResult({required this.rejected, required this.skippedOwner});

  final int rejected;
  final int skippedOwner;
}

class ProjectSyncService {
  ProjectSyncService(this._db, this._activeOwner, this._remote);

  final AppDatabase _db;
  final ActiveOwner _activeOwner;
  final SyncRemote _remote;

  Future<ProjectSyncResult> syncNow() async {
    final userId = _activeOwner.userId;
    if (userId == null) {
      return const ProjectSyncResult(rejected: 0, skippedOwner: 0);
    }

    final pending =
        await (_db.select(_db.projects)..where(
              (p) => p.userId.equals(userId) & p.syncPending.equals(true),
            ))
            .get();
    final pushed = pending.map(_toSyncProject).toList();
    final outcomes = await _remote.push(SyncTable.projects, pushed);
    if (_activeOwner.userId != userId) return _stopped(outcomes);
    final accepted = {
      for (final outcome in outcomes)
        if (outcome.isAccepted) outcome.id,
    };
    for (final row in pending) {
      if (!accepted.contains(row.id)) continue;
      await (_db.update(_db.projects)..where(
            (p) =>
                p.id.equals(row.id) &
                p.userId.equals(userId) &
                p.updatedAt.equals(row.updatedAt),
          ))
          .write(const ProjectsCompanion(syncPending: Value(false)));
    }

    final cursorRow =
        await (_db.select(_db.syncPullCursors)..where(
              (c) =>
                  c.userId.equals(userId) &
                  c.syncTable.equals(SyncTable.projects.name),
            ))
            .getSingleOrNull();
    var cursor = cursorRow?.cursor.toUtc();
    var skippedOwner = 0;
    var keepPulling = true;
    while (keepPulling) {
      final page = await _remote.pullSince(SyncTable.projects, cursor);
      if (_activeOwner.userId != userId) return _stopped(outcomes);
      await _db.transaction(() async {
        if (_activeOwner.userId != userId) return;
        for (final remote in page.projects) {
          if (remote.userId != userId) {
            skippedOwner++;
            continue;
          }
          final local = await (_db.select(
            _db.projects,
          )..where((p) => p.id.equals(remote.id))).getSingleOrNull();
          if (local != null && local.userId != userId) {
            skippedOwner++;
            continue;
          }
          if (local == null) {
            await _db.into(_db.projects).insert(_toLocal(remote));
          } else if (remote.updatedAt.isAfter(local.updatedAt)) {
            await (_db.update(_db.projects)
                  ..where((p) => p.id.equals(remote.id)))
                .write(_toLocal(remote).toCompanion(false));
          }
        }
        final next = page.nextCursor;
        if (next != null) {
          await _db
              .into(_db.syncPullCursors)
              .insertOnConflictUpdate(
                SyncPullCursorsCompanion.insert(
                  userId: userId,
                  syncTable: SyncTable.projects.name,
                  cursor: next.toUtc(),
                ),
              );
          cursor = next.toUtc();
        }
      });
      if (_activeOwner.userId != userId) return _stopped(outcomes);
      keepPulling = page.hasMore;
      if (page.hasMore && page.nextCursor == null) {
        throw StateError('Paged sync response did not advance its cursor.');
      }
    }

    return ProjectSyncResult(
      rejected: outcomes.where((outcome) => !outcome.isAccepted).length,
      skippedOwner: skippedOwner,
    );
  }

  ProjectSyncResult _stopped(List<SyncPushOutcome> outcomes) =>
      ProjectSyncResult(
        rejected: outcomes.where((outcome) => !outcome.isAccepted).length,
        skippedOwner: 0,
      );

  SyncProject _toSyncProject(ProjectRow row) => SyncProject(
    id: row.id,
    userId: row.userId!,
    name: row.name,
    color: row.color,
    startDate: row.startDate,
    endDate: row.endDate,
    createdAt: row.createdAt.toUtc(),
    updatedAt: row.updatedAt.toUtc(),
    deletedAt: row.deletedAt?.toUtc(),
  );

  ProjectRow _toLocal(SyncProject row) => ProjectRow(
    id: row.id,
    userId: row.userId,
    name: row.name,
    color: row.color,
    startDate: row.startDate,
    endDate: row.endDate,
    createdAt: row.createdAt.toUtc(),
    updatedAt: row.updatedAt.toUtc(),
    deletedAt: row.deletedAt?.toUtc(),
    syncPending: false,
  );
}
