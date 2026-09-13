import 'dart:async';

import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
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

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    owner = ActiveOwner();
    projects = ProjectRepositoryImpl(db, activeOwner: owner);
    tasks = TaskRepositoryImpl(db, activeOwner: owner);
    events = EventRepositoryImpl(db, activeOwner: owner);
    subscriptions = SubscriptionRepositoryImpl(db, activeOwner: owner);
  });

  tearDown(() async {
    await owner.close();
    await db.close();
  });

  test('Guest and Users only read rows owned by the active identity', () async {
    await projects.create(name: 'Guest project', color: 'green');
    await tasks.create(title: 'Guest task');
    await subscriptions.create(
      name: 'Guest sub',
      category: SubCategory.other,
      billingCycle: BillingCycle.monthly,
      price: 99,
      nextBillingDate: DateTime(2026, 9, 20),
    );

    owner.setUserId('user-a');
    await projects.create(name: 'A project', color: 'blue');
    await tasks.create(title: 'A task');
    await events.create(
      title: 'A event',
      date: DateTime(2026, 9, 20),
      start: const Duration(hours: 9),
      end: const Duration(hours: 10),
      kind: EventKind.online,
    );

    expect(
      (await projects.watchAll().first).map((project) => project.name),
      ['A project'],
    );
    expect(
      (await tasks.watchAll().first).map((task) => task.title),
      ['A task'],
    );
    expect(
      (await events.watchByDate(DateTime(2026, 9, 20)).first).map(
        (event) => event.title,
      ),
      ['A event'],
    );
    expect(await subscriptions.watchAll().first, isEmpty);

    owner.setUserId(null);
    expect(
      (await projects.watchAll().first).map((project) => project.name),
      ['Guest project'],
    );
    expect(
      (await tasks.watchAll().first).map((task) => task.title),
      ['Guest task'],
    );
    expect(
      (await subscriptions.watchAll().first).map((sub) => sub.name),
      ['Guest sub'],
    );
    expect(
      await events.watchByDate(DateTime(2026, 9, 20)).first,
      isEmpty,
    );
  });

  test('writes stamp the active owner in every application table', () async {
    owner.setUserId('user-a');
    final project = await projects.create(name: 'A', color: 'green');
    await tasks.create(title: 'Task A', projectId: project.id);
    await events.create(
      title: 'Event A',
      date: DateTime(2026, 9, 20),
      start: const Duration(hours: 9),
      end: const Duration(hours: 10),
      kind: EventKind.online,
      projectId: project.id,
    );
    await subscriptions.create(
      name: 'Sub A',
      category: SubCategory.other,
      billingCycle: BillingCycle.monthly,
      price: 99,
      nextBillingDate: DateTime(2026, 9, 20),
    );

    expect((await db.select(db.projects).getSingle()).userId, 'user-a');
    expect((await db.select(db.tasks).getSingle()).userId, 'user-a');
    expect((await db.select(db.events).getSingle()).userId, 'user-a');
    expect((await db.select(db.subscriptions).getSingle()).userId, 'user-a');
  });

  test('another User cannot update or delete rows they do not own', () async {
    owner.setUserId('user-a');
    final project = await projects.create(name: 'A', color: 'green');
    final task = await tasks.create(title: 'Task A');
    final event = await events.create(
      title: 'Event A',
      date: DateTime(2026, 9, 20),
      start: const Duration(hours: 9),
      end: const Duration(hours: 10),
      kind: EventKind.online,
    );
    final sub = await subscriptions.create(
      name: 'Sub A',
      category: SubCategory.other,
      billingCycle: BillingCycle.monthly,
      price: 99,
      nextBillingDate: DateTime(2026, 9, 20),
    );

    owner.setUserId('user-b');
    await expectLater(
      projects.update(project.copyWith(name: 'stolen')),
      throwsStateError,
    );
    await expectLater(
      tasks.update(task.copyWith(title: 'stolen')),
      throwsStateError,
    );
    await expectLater(
      events.update(event.copyWith(title: 'stolen')),
      throwsStateError,
    );
    await expectLater(
      subscriptions.update(sub.copyWith(name: 'stolen')),
      throwsStateError,
    );

    await projects.delete(project.id);
    await tasks.delete(task.id);
    await events.delete(event.id);
    await subscriptions.delete(sub.id);

    expect(await db.select(db.projects).get(), hasLength(1));
    expect(await db.select(db.tasks).get(), hasLength(1));
    expect(await db.select(db.events).get(), hasLength(1));
    expect(await db.select(db.subscriptions).get(), hasLength(1));
  });

  test('Task and Event reject a Project owned by another identity', () async {
    owner.setUserId('user-a');
    final project = await projects.create(name: 'A', color: 'green');

    owner.setUserId('user-b');
    await expectLater(
      tasks.create(title: 'Wrong task', projectId: project.id),
      throwsStateError,
    );
    await expectLater(
      events.create(
        title: 'Wrong event',
        date: DateTime(2026, 9, 20),
        start: const Duration(hours: 9),
        end: const Duration(hours: 10),
        kind: EventKind.online,
        projectId: project.id,
      ),
      throwsStateError,
    );
  });

  test(
    'deleting a Project clears links without changing child owners',
    () async {
      owner.setUserId('user-a');
      final project = await projects.create(name: 'A', color: 'green');
      await tasks.create(title: 'Task A', projectId: project.id);
      await events.create(
        title: 'Event A',
        date: DateTime(2026, 9, 20),
        start: const Duration(hours: 9),
        end: const Duration(hours: 10),
        kind: EventKind.online,
        projectId: project.id,
      );

      await projects.delete(project.id);

      final task = await db.select(db.tasks).getSingle();
      final event = await db.select(db.events).getSingle();
      expect(task.projectId, isNull);
      expect(event.projectId, isNull);
      expect(task.userId, 'user-a');
      expect(event.userId, 'user-a');
    },
  );

  test(
    'an existing watch switches datasets when active owner changes',
    () async {
      await projects.create(name: 'Guest', color: 'green');
      owner.setUserId('user-a');
      await projects.create(name: 'A', color: 'blue');
      owner.setUserId(null);

      final emissions = <List<String>>[];
      final subscription = projects.watchAll().listen(
        (rows) => emissions.add(rows.map((row) => row.name).toList()),
      );
      await pumpEventQueue();

      owner.setUserId('user-a');
      await pumpEventQueue();

      await subscription.cancel();
      expect(emissions, [
        ['Guest'],
        ['A'],
      ]);
    },
  );

  test('cancelling an owned watch completes without deadlocking', () async {
    await projects.create(name: 'Guest', color: 'green');
    final subscription = projects.watchAll().listen((_) {});
    await pumpEventQueue();

    await subscription.cancel().timeout(const Duration(seconds: 1));
  });

  test('an unlistened binding does not block owner shutdown', () async {
    final stream = owner.bind<int>((_) => Stream.value(1));
    await owner.close().timeout(const Duration(seconds: 1));
    expect(await stream.toList(), isEmpty);
  });

  test('owner switch delivers new data before old cleanup finishes', () async {
    final release = Completer<void>();
    final guest = StreamController<int>(onCancel: () => release.future);
    final user = StreamController<int>();
    final values = <int>[];
    final subscription = owner
        .bind((id) => id == null ? guest.stream : user.stream)
        .listen(values.add);
    guest.add(1);
    // This queued Guest event must not escape after the owner changes.
    owner.setUserId('user-a');
    user.add(2);
    await pumpEventQueue();
    expect(values, [2]);

    var closed = false;
    final closing = owner.close().then((_) => closed = true);
    await pumpEventQueue();
    expect(closed, isFalse);
    release.complete();
    await closing.timeout(const Duration(seconds: 1));
    await subscription.cancel();
    await guest.close();
    await user.close();
  });

  test(
    'consumer cancel and owner close wait for source cleanup',
    () async {
      final releaseCleanup = Completer<void>();
      final source = StreamController<int>(
        onCancel: () => releaseCleanup.future,
      );
      final subscription = owner.bind<int>((_) => source.stream).listen((_) {});
      await pumpEventQueue();
      expect(source.hasListener, isTrue);

      var cancelled = false;
      final cancel = subscription.cancel().then((_) => cancelled = true);
      await pumpEventQueue();
      expect(cancelled, isFalse);

      var ownerClosed = false;
      final ownerClose = owner.close().then((_) => ownerClosed = true);
      await pumpEventQueue();
      expect(ownerClosed, isFalse);

      releaseCleanup.complete();
      await cancel.timeout(const Duration(seconds: 1));
      await ownerClose.timeout(const Duration(seconds: 1));
      expect(ownerClosed, isTrue);
      await source.close();
    },
  );
}
