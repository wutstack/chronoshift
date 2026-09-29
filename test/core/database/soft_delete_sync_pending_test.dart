import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/auth/data/drift_guest_data_claim_repository.dart';
import 'package:chronoshifts/features/space/data/repositories/project_repository_impl.dart';
import 'package:chronoshifts/features/space/data/repositories/task_repository_impl.dart';
import 'package:chronoshifts/features/sub/data/repositories/subscription_repository_impl.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/time/data/repositories/event_repository_impl.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'local writes are pending and deleted rows disappear without purge',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      final owner = ActiveOwner();
      addTearDown(() async {
        await owner.close();
        await db.close();
      });
      final projects = ProjectRepositoryImpl(db, activeOwner: owner);
      final tasks = TaskRepositoryImpl(db, activeOwner: owner);
      final events = EventRepositoryImpl(db, activeOwner: owner);
      final subscriptions = SubscriptionRepositoryImpl(db, activeOwner: owner);

      final project = await projects.create(name: 'Project', color: 'green');
      final task = await tasks.create(title: 'Task', projectId: project.id);
      final event = await events.create(
        title: 'Event',
        date: DateTime(2026, 9, 29),
        start: const Duration(hours: 9),
        end: const Duration(hours: 10),
        kind: EventKind.online,
        projectId: project.id,
      );
      final sub = await subscriptions.create(
        name: 'Sub',
        category: SubCategory.other,
        billingCycle: BillingCycle.monthly,
        price: 99,
        nextBillingDate: DateTime(2026, 9, 30),
      );

      expect((await db.select(db.projects).getSingle()).syncPending, isTrue);
      expect((await db.select(db.tasks).getSingle()).syncPending, isTrue);
      expect((await db.select(db.events).getSingle()).syncPending, isTrue);
      expect(
        (await db.select(db.subscriptions).getSingle()).syncPending,
        isTrue,
      );

      await tasks.delete(task.id);
      await events.delete(event.id);
      await subscriptions.delete(sub.id);

      expect(await tasks.watchAll().first, isEmpty);
      expect(await events.watchByDate(DateTime(2026, 9, 29)).first, isEmpty);
      expect(await subscriptions.watchAll().first, isEmpty);

      final taskRow = await db.select(db.tasks).getSingle();
      final eventRow = await db.select(db.events).getSingle();
      final subRow = await db.select(db.subscriptions).getSingle();
      expect(taskRow.deletedAt, isNotNull);
      expect(eventRow.deletedAt, isNotNull);
      expect(subRow.deletedAt, isNotNull);
      expect(taskRow.syncPending, isTrue);
      expect(eventRow.syncPending, isTrue);
      expect(subRow.syncPending, isTrue);
    },
  );
  test(
    'deleting a Project tombstones it and moves active children to Inbox',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      final owner = ActiveOwner()..setUserId('user-a');
      addTearDown(() async {
        await owner.close();
        await db.close();
      });
      final projects = ProjectRepositoryImpl(db, activeOwner: owner);
      final tasks = TaskRepositoryImpl(db, activeOwner: owner);
      final events = EventRepositoryImpl(db, activeOwner: owner);

      final project = await projects.create(name: 'Project', color: 'green');
      await tasks.create(title: 'Task', projectId: project.id);
      await events.create(
        title: 'Event',
        date: DateTime(2026, 9, 29),
        start: const Duration(hours: 9),
        end: const Duration(hours: 10),
        kind: EventKind.online,
        projectId: project.id,
      );

      final taskBefore = await db.select(db.tasks).getSingle();
      final eventBefore = await db.select(db.events).getSingle();
      await projects.delete(project.id);

      expect(await projects.watchAll().first, isEmpty);
      final projectRow = await db.select(db.projects).getSingle();
      final taskRow = await db.select(db.tasks).getSingle();
      final eventRow = await db.select(db.events).getSingle();
      expect(projectRow.deletedAt, isNotNull);
      expect(projectRow.syncPending, isTrue);
      expect(taskRow.projectId, isNull);
      expect(eventRow.projectId, isNull);
      expect(taskRow.updatedAt.isAfter(taskBefore.updatedAt), isTrue);
      expect(eventRow.updatedAt.isAfter(eventBefore.updatedAt), isTrue);
      expect(taskRow.syncPending, isTrue);
      expect(eventRow.syncPending, isTrue);
    },
  );

  test(
    'children of a remotely tombstoned Project are exposed as Inbox',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      final owner = ActiveOwner()..setUserId('user-a');
      addTearDown(() async {
        await owner.close();
        await db.close();
      });
      final projects = ProjectRepositoryImpl(db, activeOwner: owner);
      final tasks = TaskRepositoryImpl(db, activeOwner: owner);
      final events = EventRepositoryImpl(db, activeOwner: owner);

      final project = await projects.create(name: 'Project', color: 'green');
      await tasks.create(title: 'Task', projectId: project.id);
      await events.create(
        title: 'Event',
        date: DateTime(2026, 9, 29),
        start: const Duration(hours: 9),
        end: const Duration(hours: 10),
        kind: EventKind.online,
        projectId: project.id,
      );
      await (db.update(
        db.projects,
      )..where((p) => p.id.equals(project.id))).write(
        ProjectsCompanion(deletedAt: Value(DateTime.utc(2026, 9, 29, 12))),
      );

      expect((await tasks.watchAll().first).single.projectId, isNull);
      expect(
        (await events.watchByDate(DateTime(2026, 9, 29)).first)
            .single
            .projectId,
        isNull,
      );
    },
  );

  test(
    'Guest claim ignores tombstones and marks claimed rows pending',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      final owner = ActiveOwner();
      addTearDown(() async {
        await owner.close();
        await db.close();
      });
      final projects = ProjectRepositoryImpl(db, activeOwner: owner);
      final tasks = TaskRepositoryImpl(db, activeOwner: owner);
      final claims = DriftGuestDataClaimRepository(db);

      final deleted = await tasks.create(title: 'Deleted Guest task');
      await tasks.delete(deleted.id);
      await projects.create(name: 'Live Guest project', color: 'green');

      final summary = await claims.inspectGuestData();
      expect(summary.projects, 1);
      expect(summary.tasks, 0);

      final before = await db.select(db.projects).getSingle();
      await Future<void>.delayed(const Duration(milliseconds: 1));
      await claims.claimAll('user-a');

      final claimed = await db.select(db.projects).getSingle();
      final tombstone = await db.select(db.tasks).getSingle();
      expect(claimed.userId, 'user-a');
      expect(claimed.syncPending, isTrue);
      expect(claimed.updatedAt.isAfter(before.updatedAt), isTrue);
      expect(tombstone.userId, isNull);
      expect(tombstone.deletedAt, isNotNull);
    },
  );
  test(
    'cross-owner Project references are exposed as Inbox, not as visible links',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      final owner = ActiveOwner()..setUserId('user-b');
      addTearDown(() async {
        await owner.close();
        await db.close();
      });
      final projects = ProjectRepositoryImpl(db, activeOwner: owner);
      final tasks = TaskRepositoryImpl(db, activeOwner: owner);
      final events = EventRepositoryImpl(db, activeOwner: owner);

      final otherProject = await projects.create(
        name: 'User B project',
        color: 'green',
      );
      final now = DateTime.now().toUtc().toIso8601String();
      await db.customStatement(
        'INSERT INTO tasks '
        '(id, user_id, project_id, title, done, start_date, end_date, detail, '
        'note, created_at, updated_at, sync_pending) '
        'VALUES (?, ?, ?, ?, 0, NULL, NULL, ?, ?, ?, ?, 1)',
        [
          'user-a-task',
          'user-a',
          otherProject.id,
          'User A task',
          '',
          '',
          now,
          now,
        ],
      );
      await db.customStatement(
        'INSERT INTO events '
        '(id, user_id, project_id, title, event_date, start_time, end_time, '
        'kind, meeting_link, travel_minutes, created_at, updated_at, '
        'sync_pending) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1)',
        [
          'user-a-event',
          'user-a',
          otherProject.id,
          'User A event',
          '2026-09-29',
          '09:00',
          '10:00',
          'online',
          '',
          30,
          now,
          now,
        ],
      );

      owner.setUserId('user-a');

      expect((await tasks.watchAll().first).single.projectId, isNull);
      expect(
        (await events.watchByDate(DateTime(2026, 9, 29)).first)
            .single
            .projectId,
        isNull,
      );
    },
  );
}
