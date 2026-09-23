import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/auth/data/drift_guest_data_claim_repository.dart';
import 'package:chronoshifts/features/space/data/repositories/project_repository_impl.dart';
import 'package:chronoshifts/features/space/data/repositories/task_repository_impl.dart';
import 'package:chronoshifts/features/sub/data/repositories/subscription_repository_impl.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/time/data/repositories/event_repository_impl.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ActiveOwner owner;
  late ProjectRepositoryImpl projects;
  late TaskRepositoryImpl tasks;
  late EventRepositoryImpl events;
  late SubscriptionRepositoryImpl subscriptions;
  late DriftGuestDataClaimRepository claims;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    owner = ActiveOwner();
    projects = ProjectRepositoryImpl(db, activeOwner: owner);
    tasks = TaskRepositoryImpl(db, activeOwner: owner);
    events = EventRepositoryImpl(db, activeOwner: owner);
    subscriptions = SubscriptionRepositoryImpl(db, activeOwner: owner);
    claims = DriftGuestDataClaimRepository(db);
  });

  tearDown(() async {
    await owner.close();
    await db.close();
  });

  Future<void> seedGuestGraph() async {
    final project = await projects.create(
      name: 'Guest project',
      color: 'green',
    );
    await tasks.create(title: 'Guest task', projectId: project.id);
    await events.create(
      title: 'Guest event',
      date: DateTime(2026, 9, 20),
      start: const Duration(hours: 9),
      end: const Duration(hours: 10),
      kind: EventKind.online,
      projectId: project.id,
    );
    await subscriptions.create(
      name: 'Guest sub',
      category: SubCategory.other,
      billingCycle: BillingCycle.monthly,
      price: 99,
      nextBillingDate: DateTime(2026, 9, 20),
    );
  }

  test('inspect reports only rows that are still Guest-owned', () async {
    await seedGuestGraph();
    owner.setUserId('user-a');
    await projects.create(name: 'A project', color: 'blue');

    final summary = await claims.inspectGuestData();

    expect(summary.projects, 1);
    expect(summary.tasks, 1);
    expect(summary.events, 1);
    expect(summary.subscriptions, 1);
    expect(summary.total, 4);
    expect(summary.hasData, isTrue);
    expect(summary.fingerprint, isNotEmpty);

    final sameSnapshot = await claims.inspectGuestData();
    expect(sameSnapshot.fingerprint, summary.fingerprint);

    owner.setUserId(null);
    await projects.create(name: 'Another Guest project', color: 'red');
    final changedSnapshot = await claims.inspectGuestData();
    expect(changedSnapshot.fingerprint, isNot(summary.fingerprint));
  });

  test(
    'claim atomically moves all Guest rows and preserves project links',
    () async {
      await seedGuestGraph();
      final beforeTask = await db.select(db.tasks).getSingle();
      final beforeEvent = await db.select(db.events).getSingle();

      await claims.claimAll('user-b');

      expect((await db.select(db.projects).getSingle()).userId, 'user-b');
      final task = await db.select(db.tasks).getSingle();
      final event = await db.select(db.events).getSingle();
      expect(task.userId, 'user-b');
      expect(event.userId, 'user-b');
      expect((await db.select(db.subscriptions).getSingle()).userId, 'user-b');
      expect(task.projectId, beforeTask.projectId);
      expect(event.projectId, beforeEvent.projectId);
    },
  );

  test('claim never changes rows already owned by another User', () async {
    owner.setUserId('user-a');
    final userAProject = await projects.create(
      name: 'A project',
      color: 'blue',
    );
    await tasks.create(title: 'A task', projectId: userAProject.id);
    owner.setUserId(null);
    await projects.create(name: 'Guest project', color: 'green');

    await claims.claimAll('user-b');

    final rows = await db.select(db.projects).get();
    final a = rows.singleWhere((row) => row.name == 'A project');
    final guest = rows.singleWhere((row) => row.name == 'Guest project');
    expect(a.userId, 'user-a');
    expect(guest.userId, 'user-b');
    expect((await db.select(db.tasks).getSingle()).userId, 'user-a');
  });

  test(
    'decline switches dataset without changing any Guest ownership',
    () async {
      await seedGuestGraph();
      owner.setUserId('user-a');
      await projects.create(name: 'A project', color: 'blue');

      final projectRows = await db.select(db.projects).get();
      final guestProject = projectRows.singleWhere(
        (row) => row.name == 'Guest project',
      );
      final userProject = projectRows.singleWhere(
        (row) => row.name == 'A project',
      );

      expect(owner.userId, 'user-a');
      expect(guestProject.userId, isNull);
      expect(userProject.userId, 'user-a');
      expect((await db.select(db.tasks).getSingle()).userId, isNull);
      expect((await db.select(db.events).getSingle()).userId, isNull);
      expect((await db.select(db.subscriptions).getSingle()).userId, isNull);
      expect((await claims.inspectGuestData()).total, 4);
    },
  );

  test(
    'transaction failure rolls every table back and can be retried',
    () async {
      await seedGuestGraph();
      await db.customStatement('''
      CREATE TRIGGER fail_subscription_claim
      BEFORE UPDATE OF user_id ON subscriptions
      WHEN OLD.user_id IS NULL AND NEW.user_id IS NOT NULL
      BEGIN
        SELECT RAISE(ABORT, 'forced claim failure');
      END;
    ''');

      await expectLater(claims.claimAll('user-a'), throwsA(anything));

      expect((await db.select(db.projects).getSingle()).userId, isNull);
      expect((await db.select(db.tasks).getSingle()).userId, isNull);
      expect((await db.select(db.events).getSingle()).userId, isNull);
      expect((await db.select(db.subscriptions).getSingle()).userId, isNull);

      await db.customStatement('DROP TRIGGER fail_subscription_claim');
      await claims.claimAll('user-a');
      expect((await claims.inspectGuestData()).hasData, isFalse);
    },
  );

  test('no-op claim leaves an existing User dataset unchanged', () async {
    owner.setUserId('user-a');
    final project = await projects.create(name: 'A project', color: 'blue');

    expect((await claims.inspectGuestData()).hasData, isFalse);
    await claims.claimAll('user-b');

    final row = await db.select(db.projects).getSingle();
    expect(row.id, project.id);
    expect(row.userId, 'user-a');
  });
}
