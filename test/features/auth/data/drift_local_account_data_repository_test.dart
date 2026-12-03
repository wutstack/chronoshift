import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/auth/data/drift_local_account_data_repository.dart';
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
  late DriftLocalAccountDataRepository localData;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    owner = ActiveOwner();
    projects = ProjectRepositoryImpl(db, activeOwner: owner);
    tasks = TaskRepositoryImpl(db, activeOwner: owner);
    events = EventRepositoryImpl(db, activeOwner: owner);
    subscriptions = SubscriptionRepositoryImpl(db, activeOwner: owner);
    localData = DriftLocalAccountDataRepository(db);
  });

  tearDown(() async {
    await owner.close();
    await db.close();
  });

  /// ข้อมูลครบสี่ตาราง แถวที่ลบแบบ soft delete แล้ว และ sync cursor
  Future<void> seed(String label, String? userId) async {
    owner.setUserId(userId);
    final project = await projects.create(
      name: '$label project',
      color: 'green',
    );
    await tasks.create(title: '$label task', projectId: project.id);
    await events.create(
      title: '$label event',
      date: DateTime(2026, 12, 3),
      start: const Duration(hours: 9),
      end: const Duration(hours: 10),
      kind: EventKind.online,
      projectId: project.id,
    );
    await subscriptions.create(
      name: '$label sub',
      category: SubCategory.other,
      billingCycle: BillingCycle.monthly,
      price: 99,
      nextBillingDate: DateTime(2026, 12, 3),
    );
    final deleted = await projects.create(
      name: '$label deleted project',
      color: 'green',
    );
    await projects.delete(deleted.id);
    if (userId != null) {
      for (final table in ['projects', 'tasks']) {
        await db
            .into(db.syncPullCursors)
            .insert(
              SyncPullCursorsCompanion.insert(
                userId: userId,
                syncTable: table,
                cursor: DateTime.utc(2026, 12),
              ),
            );
      }
    }
  }

  Future<Map<String?, int>> rowsByOwner() async {
    final counts = <String?, int>{};
    void count(Iterable<String?> owners) {
      for (final userId in owners) {
        counts[userId] = (counts[userId] ?? 0) + 1;
      }
    }

    count((await db.select(db.projects).get()).map((row) => row.userId));
    count((await db.select(db.tasks).get()).map((row) => row.userId));
    count((await db.select(db.events).get()).map((row) => row.userId));
    count((await db.select(db.subscriptions).get()).map((row) => row.userId));
    return counts;
  }

  Future<Set<String>> cursorOwners() async =>
      (await db.select(db.syncPullCursors).get())
          .map((row) => row.userId)
          .toSet();

  test('ลบทุกแถวของ User นั้น รวมแถวที่ลบไว้แล้วและ sync cursor', () async {
    await seed('Guest', null);
    await seed('A', 'user-a');
    await seed('B', 'user-b');
    expect(await rowsByOwner(), {null: 5, 'user-a': 5, 'user-b': 5});
    expect(await cursorOwners(), {'user-a', 'user-b'});

    await localData.deleteAllOf('user-a');

    expect(await rowsByOwner(), {null: 5, 'user-b': 5});
    expect(await cursorOwners(), {'user-b'});
  });

  test('ข้อมูล Guest และ User อื่นยังใช้งานได้ครบหลังลบ', () async {
    await seed('Guest', null);
    await seed('A', 'user-a');
    await seed('B', 'user-b');

    await localData.deleteAllOf('user-a');

    owner.setUserId(null);
    final guestTasks = await tasks.watchAll().first;
    expect(guestTasks.map((task) => task.title), ['Guest task']);
    expect(guestTasks.single.projectId, isNotNull);

    owner.setUserId('user-b');
    final userBEvents = await events.watchByDate(DateTime(2026, 12, 3)).first;
    expect(userBEvents.map((event) => event.title), ['B event']);
    expect(userBEvents.single.projectId, isNotNull);
  });

  test('User ที่ไม่มีข้อมูลบนเครื่อง ลบได้โดยไม่แตะใคร', () async {
    await seed('Guest', null);

    await localData.deleteAllOf('user-a');

    expect(await rowsByOwner(), {null: 5});
  });
}
