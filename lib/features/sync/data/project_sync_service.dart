import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sync/domain/sync_remote.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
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
    var rejected = 0;
    var skipped = 0;
    for (final table in SyncTable.values) {
      if (_activeOwner.userId != userId) break;
      final result = await _syncTable(table, userId);
      rejected += result.rejected;
      skipped += result.skippedOwner;
    }
    if (_activeOwner.userId == userId) {
      final reconciled = await _moveChildrenOfDeletedProjectsToInbox(userId);
      if (reconciled.tasks.isNotEmpty && _activeOwner.userId == userId) {
        final result = await _pushTable(
          SyncTable.tasks,
          userId,
          onlyIds: reconciled.tasks,
        );
        rejected += result.rejected;
      }
      if (reconciled.events.isNotEmpty && _activeOwner.userId == userId) {
        final result = await _pushTable(
          SyncTable.events,
          userId,
          onlyIds: reconciled.events,
        );
        rejected += result.rejected;
      }
    }
    return ProjectSyncResult(rejected: rejected, skippedOwner: skipped);
  }

  Future<ProjectSyncResult> _syncTable(SyncTable table, String userId) async {
    final pushResult = await _pushTable(table, userId);
    if (_activeOwner.userId != userId) return pushResult;

    final cursorRow =
        await (_db.select(_db.syncPullCursors)..where(
              (c) => c.userId.equals(userId) & c.syncTable.equals(table.name),
            ))
            .getSingleOrNull();
    var cursor = cursorRow?.cursor.toUtc();
    var skipped = 0;
    var more = true;
    while (more) {
      final page = await _remote.pullSince(table, cursor);
      if (_activeOwner.userId != userId) break;
      await _db.transaction(() async {
        for (final remote in page.projects) {
          if (remote.userId != userId) {
            skipped++;
            continue;
          }
          if (await _ownerCollision(table, remote.id, userId)) {
            skipped++;
            continue;
          }
          await _applyRemote(table, remote);
        }
        if (page.nextCursor != null) {
          cursor = page.nextCursor!.toUtc();
          await _db
              .into(_db.syncPullCursors)
              .insertOnConflictUpdate(
                SyncPullCursorsCompanion.insert(
                  userId: userId,
                  syncTable: table.name,
                  cursor: cursor!,
                ),
              );
        }
      });
      more = page.hasMore;
      if (more && page.nextCursor == null) {
        throw StateError('Paged sync response did not advance its cursor.');
      }
    }
    return ProjectSyncResult(
      rejected: pushResult.rejected,
      skippedOwner: pushResult.skippedOwner + skipped,
    );
  }

  Future<ProjectSyncResult> _pushTable(
    SyncTable table,
    String userId, {
    Set<String>? onlyIds,
  }) async {
    final allPending = await _pending(table, userId);
    final pending = onlyIds == null
        ? allPending
        : allPending.where((row) => onlyIds.contains(row.id)).toList();
    final outcomes = await _remote.push(table, pending);
    if (_activeOwner.userId != userId) {
      return ProjectSyncResult(
        rejected: outcomes.where((o) => !o.isAccepted).length,
        skippedOwner: 0,
      );
    }
    final accepted = {
      for (final outcome in outcomes)
        if (outcome.isAccepted) outcome.id,
    };
    for (final row in pending) {
      if (accepted.contains(row.id)) {
        await _clearPending(table, userId, row.id, row.updatedAt);
      }
    }
    return ProjectSyncResult(
      rejected: outcomes.where((o) => !o.isAccepted).length,
      skippedOwner: 0,
    );
  }

  Future<List<SyncProject>> _pending(SyncTable table, String userId) async {
    switch (table) {
      case SyncTable.projects:
        final rows =
            await (_db.select(_db.projects)..where(
                  (r) => r.userId.equals(userId) & r.syncPending.equals(true),
                ))
                .get();
        return rows
            .map(
              (r) => SyncProject(
                id: r.id,
                userId: r.userId!,
                name: r.name,
                color: r.color,
                startDate: r.startDate,
                endDate: r.endDate,
                createdAt: r.createdAt.toUtc(),
                updatedAt: r.updatedAt.toUtc(),
                deletedAt: r.deletedAt?.toUtc(),
              ),
            )
            .toList();
      case SyncTable.tasks:
        final rows =
            await (_db.select(_db.tasks)..where(
                  (r) => r.userId.equals(userId) & r.syncPending.equals(true),
                ))
                .get();
        return rows
            .map(
              (r) => SyncProject(
                id: r.id,
                userId: r.userId!,
                projectId: r.projectId,
                title: r.title,
                done: r.done,
                startDate: r.startDate,
                endDate: r.endDate,
                detail: r.detail,
                note: r.note,
                createdAt: r.createdAt.toUtc(),
                updatedAt: r.updatedAt.toUtc(),
                deletedAt: r.deletedAt?.toUtc(),
              ),
            )
            .toList();
      case SyncTable.events:
        final rows =
            await (_db.select(_db.events)..where(
                  (r) => r.userId.equals(userId) & r.syncPending.equals(true),
                ))
                .get();
        return rows
            .map(
              (r) => SyncProject(
                id: r.id,
                userId: r.userId!,
                projectId: r.projectId,
                title: r.title,
                eventDate: r.eventDate,
                startTime: r.startTime,
                endTime: r.endTime,
                kind: r.kind.name,
                meetingLink: r.meetingLink,
                travelMinutes: r.travelMinutes,
                reminderMinutes: r.reminderMinutes,
                alarm: r.alarm,
                createdAt: r.createdAt.toUtc(),
                updatedAt: r.updatedAt.toUtc(),
                deletedAt: r.deletedAt?.toUtc(),
              ),
            )
            .toList();
      case SyncTable.subscriptions:
        final rows =
            await (_db.select(_db.subscriptions)..where(
                  (r) => r.userId.equals(userId) & r.syncPending.equals(true),
                ))
                .get();
        return rows
            .map(
              (r) => SyncProject(
                id: r.id,
                userId: r.userId!,
                name: r.name,
                category: r.category.name,
                billingCycle: r.billingCycle.name,
                price: r.price,
                currency: r.currency,
                nextBillingDate: r.nextBillingDate,
                payment: r.payment,
                account: r.account,
                autoRenew: r.autoRenew,
                note: r.note,
                status: r.status.name,
                icon: r.icon,
                reminderDays: r.reminderDays,
                lastBilledDate: r.lastBilledDate,
                createdAt: r.createdAt.toUtc(),
                updatedAt: r.updatedAt.toUtc(),
                deletedAt: r.deletedAt?.toUtc(),
              ),
            )
            .toList();
    }
  }

  Future<void> _clearPending(
    SyncTable table,
    String userId,
    String id,
    DateTime updatedAt,
  ) async {
    switch (table) {
      case SyncTable.projects:
        await (_db.update(_db.projects)..where(
              (r) =>
                  r.id.equals(id) &
                  r.userId.equals(userId) &
                  r.updatedAt.equals(updatedAt),
            ))
            .write(const ProjectsCompanion(syncPending: Value(false)));
      case SyncTable.tasks:
        await (_db.update(_db.tasks)..where(
              (r) =>
                  r.id.equals(id) &
                  r.userId.equals(userId) &
                  r.updatedAt.equals(updatedAt),
            ))
            .write(const TasksCompanion(syncPending: Value(false)));
      case SyncTable.events:
        await (_db.update(_db.events)..where(
              (r) =>
                  r.id.equals(id) &
                  r.userId.equals(userId) &
                  r.updatedAt.equals(updatedAt),
            ))
            .write(const EventsCompanion(syncPending: Value(false)));
      case SyncTable.subscriptions:
        await (_db.update(_db.subscriptions)..where(
              (r) =>
                  r.id.equals(id) &
                  r.userId.equals(userId) &
                  r.updatedAt.equals(updatedAt),
            ))
            .write(const SubscriptionsCompanion(syncPending: Value(false)));
    }
  }

  Future<bool> _ownerCollision(
    SyncTable table,
    String id,
    String userId,
  ) async {
    final owner = switch (table) {
      SyncTable.projects => (await (_db.select(
        _db.projects,
      )..where((r) => r.id.equals(id))).getSingleOrNull())?.userId,
      SyncTable.tasks => (await (_db.select(
        _db.tasks,
      )..where((r) => r.id.equals(id))).getSingleOrNull())?.userId,
      SyncTable.events => (await (_db.select(
        _db.events,
      )..where((r) => r.id.equals(id))).getSingleOrNull())?.userId,
      SyncTable.subscriptions => (await (_db.select(
        _db.subscriptions,
      )..where((r) => r.id.equals(id))).getSingleOrNull())?.userId,
    };
    return owner != null && owner != userId;
  }

  Future<void> _applyRemote(SyncTable table, SyncProject r) async {
    switch (table) {
      case SyncTable.projects:
        final local = await (_db.select(
          _db.projects,
        )..where((x) => x.id.equals(r.id))).getSingleOrNull();
        if (local == null || r.updatedAt.isAfter(local.updatedAt)) {
          await _db
              .into(_db.projects)
              .insertOnConflictUpdate(
                ProjectsCompanion.insert(
                  id: r.id,
                  userId: Value(r.userId),
                  name: r.name!,
                  color: r.color!,
                  startDate: Value(r.startDate),
                  endDate: Value(r.endDate),
                  createdAt: r.createdAt,
                  updatedAt: r.updatedAt,
                  deletedAt: Value(r.deletedAt),
                  syncPending: const Value(false),
                ),
              );
        }
      case SyncTable.tasks:
        final local = await (_db.select(
          _db.tasks,
        )..where((x) => x.id.equals(r.id))).getSingleOrNull();
        if (local == null || r.updatedAt.isAfter(local.updatedAt)) {
          await _db
              .into(_db.tasks)
              .insertOnConflictUpdate(
                TasksCompanion.insert(
                  id: r.id,
                  userId: Value(r.userId),
                  projectId: Value(r.projectId),
                  title: r.title!,
                  done: Value(r.done!),
                  startDate: Value(r.startDate),
                  endDate: Value(r.endDate),
                  detail: Value(r.detail!),
                  note: Value(r.note!),
                  createdAt: r.createdAt,
                  updatedAt: r.updatedAt,
                  deletedAt: Value(r.deletedAt),
                  syncPending: const Value(false),
                ),
              );
        }
      case SyncTable.events:
        final local = await (_db.select(
          _db.events,
        )..where((x) => x.id.equals(r.id))).getSingleOrNull();
        if (local == null || r.updatedAt.isAfter(local.updatedAt)) {
          await _db
              .into(_db.events)
              .insertOnConflictUpdate(
                EventsCompanion.insert(
                  id: r.id,
                  userId: Value(r.userId),
                  projectId: Value(r.projectId),
                  title: r.title!,
                  eventDate: r.eventDate!,
                  startTime: r.startTime!,
                  endTime: r.endTime!,
                  kind: EventKind.values.byName(r.kind!),
                  meetingLink: Value(r.meetingLink!),
                  travelMinutes: Value(r.travelMinutes!),
                  reminderMinutes: Value(r.reminderMinutes),
                  alarm: Value(r.alarm!),
                  createdAt: r.createdAt,
                  updatedAt: r.updatedAt,
                  deletedAt: Value(r.deletedAt),
                  syncPending: const Value(false),
                ),
              );
        }
      case SyncTable.subscriptions:
        final local = await (_db.select(
          _db.subscriptions,
        )..where((x) => x.id.equals(r.id))).getSingleOrNull();
        if (local == null || r.updatedAt.isAfter(local.updatedAt)) {
          await _db
              .into(_db.subscriptions)
              .insertOnConflictUpdate(
                SubscriptionsCompanion.insert(
                  id: r.id,
                  userId: Value(r.userId),
                  name: r.name!,
                  category: SubCategory.values.byName(r.category!),
                  billingCycle: BillingCycle.values.byName(r.billingCycle!),
                  price: r.price!,
                  currency: Value(r.currency!),
                  nextBillingDate: r.nextBillingDate!,
                  payment: Value(r.payment!),
                  account: Value(r.account!),
                  autoRenew: Value(r.autoRenew!),
                  note: Value(r.note!),
                  status: SubscriptionStatus.values.byName(r.status!),
                  icon: Value(r.icon),
                  reminderDays: Value(r.reminderDays),
                  lastBilledDate: Value(r.lastBilledDate),
                  createdAt: r.createdAt,
                  updatedAt: r.updatedAt,
                  deletedAt: Value(r.deletedAt),
                  syncPending: const Value(false),
                ),
              );
        }
    }
  }

  Future<({Set<String> tasks, Set<String> events})>
  _moveChildrenOfDeletedProjectsToInbox(String userId) async {
    final movedTasks = <String>{};
    final movedEvents = <String>{};
    final deleted =
        await (_db.select(_db.projects)..where(
              (p) => p.userId.equals(userId) & p.deletedAt.isNotNull(),
            ))
            .get();
    for (final project in deleted) {
      final tasks =
          await (_db.select(_db.tasks)..where(
                (t) =>
                    t.userId.equals(userId) &
                    t.projectId.equals(project.id) &
                    t.deletedAt.isNull(),
              ))
              .get();
      for (final task in tasks) {
        final stamp =
            (task.updatedAt.isAfter(project.updatedAt)
                    ? task.updatedAt
                    : project.updatedAt)
                .add(const Duration(microseconds: 1));
        final changed =
            await (_db.update(_db.tasks)..where(
                  (t) =>
                      t.id.equals(task.id) &
                      t.userId.equals(userId) &
                      t.deletedAt.isNull(),
                ))
                .write(
                  TasksCompanion(
                    projectId: const Value(null),
                    updatedAt: Value(stamp),
                    syncPending: const Value(true),
                  ),
                );
        if (changed > 0) movedTasks.add(task.id);
      }
      final events =
          await (_db.select(_db.events)..where(
                (e) =>
                    e.userId.equals(userId) &
                    e.projectId.equals(project.id) &
                    e.deletedAt.isNull(),
              ))
              .get();
      for (final event in events) {
        final stamp =
            (event.updatedAt.isAfter(project.updatedAt)
                    ? event.updatedAt
                    : project.updatedAt)
                .add(const Duration(microseconds: 1));
        final changed =
            await (_db.update(_db.events)..where(
                  (e) =>
                      e.id.equals(event.id) &
                      e.userId.equals(userId) &
                      e.deletedAt.isNull(),
                ))
                .write(
                  EventsCompanion(
                    projectId: const Value(null),
                    updatedAt: Value(stamp),
                    syncPending: const Value(true),
                  ),
                );
        if (changed > 0) movedEvents.add(event.id);
      }
    }
    return (tasks: movedTasks, events: movedEvents);
  }
}
