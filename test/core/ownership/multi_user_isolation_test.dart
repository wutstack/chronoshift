import 'dart:io';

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

final _day = DateTime(2026, 9, 23);

class _OwnershipStack {
  _OwnershipStack(this.file);

  final File file;
  late final AppDatabase db = AppDatabase(NativeDatabase(file));
  late final ActiveOwner owner = ActiveOwner();
  late final ProjectRepositoryImpl projects = ProjectRepositoryImpl(
    db,
    activeOwner: owner,
  );
  late final TaskRepositoryImpl tasks = TaskRepositoryImpl(
    db,
    activeOwner: owner,
  );
  late final EventRepositoryImpl events = EventRepositoryImpl(
    db,
    activeOwner: owner,
  );
  late final SubscriptionRepositoryImpl subscriptions =
      SubscriptionRepositoryImpl(db, activeOwner: owner);

  bool _closed = false;

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await owner.close();
    await db.close();
  }

  Future<void> seed(String label, String? userId) async {
    owner.setUserId(userId);
    final project = await projects.create(
      name: '$label PROJECT',
      color: 'green',
    );
    await tasks.create(title: '$label TASK', projectId: project.id);
    await events.create(
      title: '$label EVENT',
      date: _day,
      start: const Duration(hours: 9),
      end: const Duration(hours: 10),
      kind: EventKind.online,
      projectId: project.id,
    );
    await subscriptions.create(
      name: '$label SUB',
      category: SubCategory.other,
      billingCycle: BillingCycle.monthly,
      price: 99,
      nextBillingDate: _day,
    );
  }

  Future<void> expectVisible(String label) async {
    expect(
      (await projects.watchAll().first).map((row) => row.name),
      ['$label PROJECT'],
    );
    expect(
      (await tasks.watchAll().first).map((row) => row.title),
      ['$label TASK'],
    );
    expect(
      (await events.watchByDate(_day).first).map((row) => row.title),
      ['$label EVENT'],
    );
    expect(
      (await subscriptions.watchAll().first).map((row) => row.name),
      ['$label SUB'],
    );
  }
}

void main() {
  test(
    'Guest, User A, and User B roundtrip to the right local dataset '
    'and survive database reopen',
    () async {
      final temp = await Directory.systemTemp.createTemp(
        'chronoshifts-ticket5-',
      );
      final file = File(
        '${temp.path}${Platform.pathSeparator}ticket5.sqlite',
      );
      var stack = _OwnershipStack(file);
      addTearDown(() async {
        await stack.close();
        if (temp.existsSync()) temp.deleteSync(recursive: true);
      });

      await stack.seed('GUEST', null);
      await stack.seed('USER A', 'user-a');
      await stack.seed('USER B', 'user-b');

      stack.owner.setUserId('user-a');
      await stack.expectVisible('USER A');

      stack.owner.setUserId(null);
      await stack.expectVisible('GUEST');

      stack.owner.setUserId('user-b');
      await stack.expectVisible('USER B');

      stack.owner.setUserId(null);
      await stack.expectVisible('GUEST');

      stack.owner.setUserId('user-a');
      await stack.expectVisible('USER A');

      final beforeRestart = await stack.db.select(stack.db.projects).get();
      expect(
        beforeRestart.map((row) => row.userId).toSet(),
        {null, 'user-a', 'user-b'},
      );

      await stack.close();
      stack = _OwnershipStack(file);

      stack.owner.setUserId('user-b');
      await stack.expectVisible('USER B');
      stack.owner.setUserId(null);
      await stack.expectVisible('GUEST');
      stack.owner.setUserId('user-a');
      await stack.expectVisible('USER A');

      final afterRestart = await stack.db.select(stack.db.projects).get();
      expect(
        afterRestart.map((row) => row.userId).toSet(),
        {null, 'user-a', 'user-b'},
        reason: 'restart/switch must never reassign stored ownership',
      );
    },
  );

  test(
    'Task and Event reject cross-owner Project references on create and update',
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

      owner.setUserId('user-a');
      final aProject = await projects.create(name: 'A', color: 'green');

      owner.setUserId('user-b');
      final bTask = await tasks.create(title: 'B task');
      final bEvent = await events.create(
        title: 'B event',
        date: _day,
        start: const Duration(hours: 9),
        end: const Duration(hours: 10),
        kind: EventKind.online,
      );

      await expectLater(
        tasks.create(title: 'wrong create', projectId: aProject.id),
        throwsStateError,
      );
      await expectLater(
        events.create(
          title: 'wrong create',
          date: _day,
          start: const Duration(hours: 11),
          end: const Duration(hours: 12),
          kind: EventKind.online,
          projectId: aProject.id,
        ),
        throwsStateError,
      );
      await expectLater(
        tasks.update(bTask.copyWith(projectId: aProject.id)),
        throwsStateError,
      );
      await expectLater(
        events.update(bEvent.copyWith(projectId: aProject.id)),
        throwsStateError,
      );

      expect((await db.select(db.tasks).getSingle()).projectId, isNull);
      expect((await db.select(db.events).getSingle()).projectId, isNull);
    },
  );

  test('User B claim changes only rows that are still Guest-owned', () async {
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
    final claims = DriftGuestDataClaimRepository(db);

    Future<void> seed(String label, String? userId) async {
      owner.setUserId(userId);
      final project = await projects.create(
        name: '$label PROJECT',
        color: 'green',
      );
      await tasks.create(title: '$label TASK', projectId: project.id);
      await events.create(
        title: '$label EVENT',
        date: _day,
        start: const Duration(hours: 9),
        end: const Duration(hours: 10),
        kind: EventKind.online,
        projectId: project.id,
      );
      await subscriptions.create(
        name: '$label SUB',
        category: SubCategory.other,
        billingCycle: BillingCycle.monthly,
        price: 99,
        nextBillingDate: _day,
      );
    }

    await seed('USER A', 'user-a');
    await seed('GUEST', null);

    await claims.claimAll('user-b');

    Future<Map<String, String?>> ownersFor(
      String table,
      String nameColumn,
    ) async {
      final rows = await db
          .customSelect(
            'SELECT $nameColumn AS name, user_id FROM $table ORDER BY name',
          )
          .get();
      return {
        for (final row in rows)
          row.read<String>('name'): row.readNullable<String>('user_id'),
      };
    }

    expect(await ownersFor('projects', 'name'), {
      'GUEST PROJECT': 'user-b',
      'USER A PROJECT': 'user-a',
    });
    expect(await ownersFor('tasks', 'title'), {
      'GUEST TASK': 'user-b',
      'USER A TASK': 'user-a',
    });
    expect(await ownersFor('events', 'title'), {
      'GUEST EVENT': 'user-b',
      'USER A EVENT': 'user-a',
    });
    expect(await ownersFor('subscriptions', 'name'), {
      'GUEST SUB': 'user-b',
      'USER A SUB': 'user-a',
    });
  });
}
