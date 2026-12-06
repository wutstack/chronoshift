import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/auth/data/drift_guest_data_claim_repository.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sync/data/project_sync_service.dart';
import 'package:chronoshifts/features/sync/domain/sync_remote.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingRemote implements SyncRemote {
  final calls = <SyncTable>[];
  String? rejectId;
  void Function(SyncTable table)? onPush;
  final cloud = <SyncTable, List<SyncProject>>{};

  @override
  Future<List<SyncPushOutcome>> push(
    SyncTable table,
    List<SyncProject> rows,
  ) async {
    calls.add(table);
    onPush?.call(table);
    return rows.map((row) {
      if (row.id == rejectId) {
        return SyncPushOutcome.rejected(row.id, 'rejected');
      }
      final rows = cloud.putIfAbsent(table, () => []);
      final existing = rows.where((r) => r.id == row.id).firstOrNull;
      if (existing == null || row.updatedAt.isAfter(existing.updatedAt)) {
        rows
          ..removeWhere((r) => r.id == row.id)
          ..add(row);
      }
      return SyncPushOutcome.accepted(row.id);
    }).toList();
  }

  @override
  Future<SyncPullPage> pullSince(SyncTable table, DateTime? cursor) async {
    calls.add(table);
    return SyncPullPage(
      projects: cloud[table] ?? const [],
      hasMore: false,
    );
  }
}

void main() {
  late AppDatabase db;
  late ActiveOwner owner;
  late _RecordingRemote remote;
  late ProjectSyncService service;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    owner = ActiveOwner('user-a');
    remote = _RecordingRemote();
    service = ProjectSyncService(db, owner, remote);
  });

  tearDown(() async {
    await owner.close();
    await db.close();
  });

  test('syncs all tables with Project push/pull before child tables', () async {
    final now = DateTime.utc(2026, 9, 30);
    await db
        .into(db.projects)
        .insert(
          ProjectsCompanion.insert(
            id: 'p',
            userId: const Value('user-a'),
            name: 'P',
            color: 'green',
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db
        .into(db.tasks)
        .insert(
          TasksCompanion.insert(
            id: 't',
            userId: const Value('user-a'),
            projectId: const Value('p'),
            title: 'T',
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db
        .into(db.events)
        .insert(
          EventsCompanion.insert(
            id: 'e',
            userId: const Value('user-a'),
            projectId: const Value('p'),
            title: 'E',
            eventDate: now,
            startTime: const Duration(hours: 9),
            endTime: const Duration(hours: 10),
            kind: EventKind.online,
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db
        .into(db.subscriptions)
        .insert(
          SubscriptionsCompanion.insert(
            id: 's',
            userId: const Value('user-a'),
            name: 'S',
            category: SubCategory.other,
            billingCycle: BillingCycle.monthly,
            price: 99,
            nextBillingDate: now,
            status: SubscriptionStatus.active,
            createdAt: now,
            updatedAt: now,
          ),
        );

    final result = await service.syncNow();

    expect(result.rejected, 0);
    expect(remote.cloud[SyncTable.tasks]!.single.id, 't');
    expect(remote.cloud[SyncTable.events]!.single.id, 'e');
    expect(remote.cloud[SyncTable.subscriptions]!.single.id, 's');
    expect(remote.calls.take(2), [SyncTable.projects, SyncTable.projects]);
    expect((await db.select(db.tasks).getSingle()).syncPending, isFalse);
    expect((await db.select(db.events).getSingle()).syncPending, isFalse);
    expect(
      (await db.select(db.subscriptions).getSingle()).syncPending,
      isFalse,
    );
  });

  test(
    'deleted Project moves Task and Event to Inbox before child push',
    () async {
      final now = DateTime.utc(2026, 9, 30);
      await db
          .into(db.projects)
          .insert(
            ProjectsCompanion.insert(
              id: 'p',
              userId: const Value('user-a'),
              name: 'P',
              color: 'green',
              createdAt: now,
              updatedAt: now,
              deletedAt: Value(now),
            ),
          );
      await db
          .into(db.tasks)
          .insert(
            TasksCompanion.insert(
              id: 't',
              userId: const Value('user-a'),
              projectId: const Value('p'),
              title: 'T',
              createdAt: now,
              updatedAt: now,
            ),
          );
      await db
          .into(db.events)
          .insert(
            EventsCompanion.insert(
              id: 'e',
              userId: const Value('user-a'),
              projectId: const Value('p'),
              title: 'E',
              eventDate: now,
              startTime: const Duration(hours: 9),
              endTime: const Duration(hours: 10),
              kind: EventKind.online,
              createdAt: now,
              updatedAt: now,
            ),
          );

      await service.syncNow();

      expect((await db.select(db.tasks).getSingle()).projectId, isNull);
      expect((await db.select(db.events).getSingle()).projectId, isNull);
      expect(remote.cloud[SyncTable.tasks]!.single.projectId, isNull);
      expect(remote.cloud[SyncTable.events]!.single.projectId, isNull);
      expect(
        (await db.select(db.tasks).getSingle()).updatedAt.isAfter(now),
        isTrue,
      );
      expect(
        (await db.select(db.events).getSingle()).updatedAt.isAfter(now),
        isTrue,
      );
    },
  );

  test('rejected row stays pending while other rows continue', () async {
    final now = DateTime.utc(2026, 9, 30);
    for (final id in ['bad', 'good']) {
      await db
          .into(db.tasks)
          .insert(
            TasksCompanion.insert(
              id: id,
              userId: const Value('user-a'),
              title: id,
              createdAt: now,
              updatedAt: now,
            ),
          );
    }
    remote.rejectId = 'bad';

    final result = await service.syncNow();

    final rows = await db.select(db.tasks).get();
    expect(result.rejected, 1);
    expect(rows.singleWhere((r) => r.id == 'bad').syncPending, isTrue);
    expect(rows.singleWhere((r) => r.id == 'good').syncPending, isFalse);
    expect(remote.cloud[SyncTable.tasks]!.single.id, 'good');
  });
  test(
    'owner change after Project push does not reconcile child rows',
    () async {
      final now = DateTime.utc(2026, 9, 30);
      await db
          .into(db.projects)
          .insert(
            ProjectsCompanion.insert(
              id: 'p',
              userId: const Value('user-a'),
              name: 'P',
              color: 'green',
              createdAt: now,
              updatedAt: now,
              deletedAt: Value(now),
            ),
          );
      await db
          .into(db.tasks)
          .insert(
            TasksCompanion.insert(
              id: 't',
              userId: const Value('user-a'),
              projectId: const Value('p'),
              title: 'T',
              createdAt: now,
              updatedAt: now,
            ),
          );
      remote.onPush = (table) {
        if (table == SyncTable.projects) owner.setUserId(null);
      };

      await service.syncNow();

      final task = await db.select(db.tasks).getSingle();
      expect(task.projectId, 'p');
      expect(task.syncPending, isTrue);
    },
  );

  test('claimed Guest rows from all four tables upload on next sync', () async {
    final now = DateTime.utc(2026, 9, 30);
    await db
        .into(db.projects)
        .insert(
          ProjectsCompanion.insert(
            id: 'p',
            name: 'P',
            color: 'green',
            createdAt: now,
            updatedAt: now,
            syncPending: const Value(false),
          ),
        );
    await db
        .into(db.tasks)
        .insert(
          TasksCompanion.insert(
            id: 't',
            projectId: const Value('p'),
            title: 'T',
            createdAt: now,
            updatedAt: now,
            syncPending: const Value(false),
          ),
        );
    await db
        .into(db.events)
        .insert(
          EventsCompanion.insert(
            id: 'e',
            projectId: const Value('p'),
            title: 'E',
            eventDate: now,
            startTime: const Duration(hours: 9),
            endTime: const Duration(hours: 10),
            kind: EventKind.online,
            createdAt: now,
            updatedAt: now,
            syncPending: const Value(false),
          ),
        );
    await db
        .into(db.subscriptions)
        .insert(
          SubscriptionsCompanion.insert(
            id: 's',
            name: 'S',
            category: SubCategory.other,
            billingCycle: BillingCycle.monthly,
            price: 99,
            nextBillingDate: now,
            status: SubscriptionStatus.active,
            createdAt: now,
            updatedAt: now,
            syncPending: const Value(false),
          ),
        );
    final claims = DriftGuestDataClaimRepository(db);
    await claims.claimAll('user-a');

    await service.syncNow();

    for (final table in SyncTable.values) {
      expect(remote.cloud[table], hasLength(1), reason: table.name);
      expect(remote.cloud[table]!.single.userId, 'user-a');
    }
  });

  test(
    'two devices converge all four tables with LWW edit conflicts',
    () async {
      final otherDb = AppDatabase(NativeDatabase.memory());
      final otherOwner = ActiveOwner('user-a');
      final otherService = ProjectSyncService(otherDb, otherOwner, remote);
      addTearDown(() async {
        await otherOwner.close();
        await otherDb.close();
      });
      final now = DateTime.utc(2026, 9, 30, 8);
      await db
          .into(db.projects)
          .insert(
            ProjectsCompanion.insert(
              id: 'p',
              userId: const Value('user-a'),
              name: 'P',
              color: 'green',
              createdAt: now,
              updatedAt: now,
            ),
          );
      await db
          .into(db.tasks)
          .insert(
            TasksCompanion.insert(
              id: 't',
              userId: const Value('user-a'),
              projectId: const Value('p'),
              title: 'old',
              createdAt: now,
              updatedAt: now,
            ),
          );
      await db
          .into(db.events)
          .insert(
            EventsCompanion.insert(
              id: 'e',
              userId: const Value('user-a'),
              projectId: const Value('p'),
              title: 'E',
              eventDate: now,
              startTime: const Duration(hours: 9),
              endTime: const Duration(hours: 10),
              kind: EventKind.online,
              createdAt: now,
              updatedAt: now,
            ),
          );
      await db
          .into(db.subscriptions)
          .insert(
            SubscriptionsCompanion.insert(
              id: 's',
              userId: const Value('user-a'),
              name: 'S',
              category: SubCategory.other,
              billingCycle: BillingCycle.monthly,
              price: 99,
              nextBillingDate: now,
              status: SubscriptionStatus.active,
              createdAt: now,
              updatedAt: now,
            ),
          );
      await service.syncNow();
      await otherService.syncNow();
      expect(await otherDb.select(otherDb.projects).get(), hasLength(1));
      expect(await otherDb.select(otherDb.tasks).get(), hasLength(1));
      expect(await otherDb.select(otherDb.events).get(), hasLength(1));
      expect(await otherDb.select(otherDb.subscriptions).get(), hasLength(1));

      final newer = now.add(const Duration(minutes: 2));
      final older = now.add(const Duration(minutes: 1));
      await (db.update(db.tasks)..where((t) => t.id.equals('t'))).write(
        TasksCompanion(
          title: const Value('newer'),
          updatedAt: Value(newer),
          syncPending: const Value(true),
        ),
      );
      await (otherDb.update(
        otherDb.tasks,
      )..where((t) => t.id.equals('t'))).write(
        TasksCompanion(
          title: const Value('older'),
          updatedAt: Value(older),
          syncPending: const Value(true),
        ),
      );
      await otherService.syncNow();
      await service.syncNow();
      await otherService.syncNow();

      expect((await otherDb.select(otherDb.tasks).getSingle()).title, 'newer');
    },
  );

  test(
    'offline Project delete plus newer Task becomes Inbox on both devices',
    () async {
      final otherDb = AppDatabase(NativeDatabase.memory());
      final otherOwner = ActiveOwner('user-a');
      final otherService = ProjectSyncService(otherDb, otherOwner, remote);
      addTearDown(() async {
        await otherOwner.close();
        await otherDb.close();
      });
      final now = DateTime.utc(2026, 9, 30, 8);
      await db
          .into(db.projects)
          .insert(
            ProjectsCompanion.insert(
              id: 'p',
              userId: const Value('user-a'),
              name: 'P',
              color: 'green',
              createdAt: now,
              updatedAt: now,
            ),
          );
      await service.syncNow();
      await otherService.syncNow();

      final deletedAt = now.add(const Duration(minutes: 1));
      await (db.update(db.projects)..where((p) => p.id.equals('p'))).write(
        ProjectsCompanion(
          deletedAt: Value(deletedAt),
          updatedAt: Value(deletedAt),
          syncPending: const Value(true),
        ),
      );
      final taskAt = now.add(const Duration(minutes: 2));
      await otherDb
          .into(otherDb.tasks)
          .insert(
            TasksCompanion.insert(
              id: 't',
              userId: const Value('user-a'),
              projectId: const Value('p'),
              title: 'late task',
              createdAt: taskAt,
              updatedAt: taskAt,
            ),
          );

      await otherService.syncNow();
      await service.syncNow();
      await otherService.syncNow();
      await service.syncNow();

      expect((await db.select(db.tasks).getSingle()).projectId, isNull);
      expect(
        (await otherDb.select(otherDb.tasks).getSingle()).projectId,
        isNull,
      );
      expect(remote.cloud[SyncTable.tasks]!.single.projectId, isNull);
    },
  );
  test(
    'pulling Project and child tombstones does not leave ghost Inbox rows',
    () async {
      final otherDb = AppDatabase(NativeDatabase.memory());
      final otherOwner = ActiveOwner('user-a');
      final otherService = ProjectSyncService(otherDb, otherOwner, remote);
      addTearDown(() async {
        await otherOwner.close();
        await otherDb.close();
      });

      final now = DateTime.utc(2026, 9, 30, 8);
      await db
          .into(db.projects)
          .insert(
            ProjectsCompanion.insert(
              id: 'p',
              userId: const Value('user-a'),
              name: 'P',
              color: 'green',
              createdAt: now,
              updatedAt: now,
            ),
          );
      await db
          .into(db.tasks)
          .insert(
            TasksCompanion.insert(
              id: 't',
              userId: const Value('user-a'),
              projectId: const Value('p'),
              title: 'T',
              createdAt: now,
              updatedAt: now,
            ),
          );
      await db
          .into(db.events)
          .insert(
            EventsCompanion.insert(
              id: 'e',
              userId: const Value('user-a'),
              projectId: const Value('p'),
              title: 'E',
              eventDate: now,
              startTime: const Duration(hours: 9),
              endTime: const Duration(hours: 10),
              kind: EventKind.online,
              createdAt: now,
              updatedAt: now,
            ),
          );

      await service.syncNow();
      await otherService.syncNow();

      final childDeletedAt = now.add(const Duration(minutes: 1));
      await (db.update(db.tasks)..where((t) => t.id.equals('t'))).write(
        TasksCompanion(
          deletedAt: Value(childDeletedAt),
          updatedAt: Value(childDeletedAt),
          syncPending: const Value(true),
        ),
      );
      await (db.update(db.events)..where((e) => e.id.equals('e'))).write(
        EventsCompanion(
          deletedAt: Value(childDeletedAt),
          updatedAt: Value(childDeletedAt),
          syncPending: const Value(true),
        ),
      );

      final projectDeletedAt = now.add(const Duration(minutes: 2));
      await (db.update(db.projects)..where((p) => p.id.equals('p'))).write(
        ProjectsCompanion(
          deletedAt: Value(projectDeletedAt),
          updatedAt: Value(projectDeletedAt),
          syncPending: const Value(true),
        ),
      );

      await service.syncNow();
      await otherService.syncNow();

      final otherProject = await otherDb.select(otherDb.projects).getSingle();
      final otherTask = await otherDb.select(otherDb.tasks).getSingle();
      final otherEvent = await otherDb.select(otherDb.events).getSingle();

      expect(otherProject.deletedAt, projectDeletedAt);
      expect(otherTask.deletedAt, childDeletedAt);
      expect(otherEvent.deletedAt, childDeletedAt);
      expect(otherTask.syncPending, isFalse);
      expect(otherEvent.syncPending, isFalse);
      expect(remote.cloud[SyncTable.tasks]!.single.deletedAt, childDeletedAt);
      expect(remote.cloud[SyncTable.events]!.single.deletedAt, childDeletedAt);
    },
  );

  test('two-device edit/delete conflict keeps the newer tombstone', () async {
    final otherDb = AppDatabase(NativeDatabase.memory());
    final otherOwner = ActiveOwner('user-a');
    final otherService = ProjectSyncService(otherDb, otherOwner, remote);
    addTearDown(() async {
      await otherOwner.close();
      await otherDb.close();
    });
    final now = DateTime.utc(2026, 9, 30, 8);
    await db
        .into(db.subscriptions)
        .insert(
          SubscriptionsCompanion.insert(
            id: 's',
            userId: const Value('user-a'),
            name: 'S',
            category: SubCategory.other,
            billingCycle: BillingCycle.monthly,
            price: 99,
            nextBillingDate: now,
            status: SubscriptionStatus.active,
            createdAt: now,
            updatedAt: now,
          ),
        );
    await service.syncNow();
    await otherService.syncNow();

    final editAt = now.add(const Duration(minutes: 1));
    await (db.update(db.subscriptions)..where((s) => s.id.equals('s'))).write(
      SubscriptionsCompanion(
        name: const Value('edited'),
        updatedAt: Value(editAt),
        syncPending: const Value(true),
      ),
    );
    final deleteAt = now.add(const Duration(minutes: 2));
    await (otherDb.update(
      otherDb.subscriptions,
    )..where((s) => s.id.equals('s'))).write(
      SubscriptionsCompanion(
        deletedAt: Value(deleteAt),
        updatedAt: Value(deleteAt),
        syncPending: const Value(true),
      ),
    );

    await service.syncNow();
    await otherService.syncNow();
    await service.syncNow();

    expect((await db.select(db.subscriptions).getSingle()).deletedAt, deleteAt);
    expect(remote.cloud[SyncTable.subscriptions]!.single.deletedAt, deleteAt);
  });

  test(
    'Service icon goes up and down: set, changed and cleared on another device',
    () async {
      final otherDb = AppDatabase(NativeDatabase.memory());
      final otherOwner = ActiveOwner('user-a');
      final otherService = ProjectSyncService(otherDb, otherOwner, remote);
      addTearDown(() async {
        await otherOwner.close();
        await otherDb.close();
      });
      final now = DateTime.utc(2026, 12, 6, 8);
      await db
          .into(db.subscriptions)
          .insert(
            SubscriptionsCompanion.insert(
              id: 's',
              userId: const Value('user-a'),
              name: 'Netflix',
              category: SubCategory.entertain,
              billingCycle: BillingCycle.monthly,
              price: 419,
              nextBillingDate: now,
              status: SubscriptionStatus.active,
              icon: const Value('netflix'),
              createdAt: now,
              updatedAt: now,
            ),
          );

      await service.syncNow();
      expect(remote.cloud[SyncTable.subscriptions]!.single.icon, 'netflix');
      await otherService.syncNow();
      Future<String?> otherIcon() async =>
          (await otherDb.select(otherDb.subscriptions).getSingle()).icon;
      expect(await otherIcon(), 'netflix');

      await (db.update(db.subscriptions)..where((s) => s.id.equals('s'))).write(
        SubscriptionsCompanion(
          icon: const Value('service-from-a-newer-app'),
          updatedAt: Value(now.add(const Duration(minutes: 1))),
          syncPending: const Value(true),
        ),
      );
      await service.syncNow();
      await otherService.syncNow();
      expect(
        await otherIcon(),
        'service-from-a-newer-app',
        reason: 'key ที่ไม่รู้จักต้องผ่านไปถึงอีกเครื่องเหมือนเดิม',
      );

      await (db.update(db.subscriptions)..where((s) => s.id.equals('s'))).write(
        SubscriptionsCompanion(
          icon: const Value(null),
          updatedAt: Value(now.add(const Duration(minutes: 2))),
          syncPending: const Value(true),
        ),
      );
      await service.syncNow();
      await otherService.syncNow();
      expect(await otherIcon(), isNull, reason: 'ล้างไอคอนก็ต้องตามไปด้วย');
      expect(remote.cloud[SyncTable.subscriptions]!.single.icon, isNull);
    },
  );

  test(
    'reminder fields and last billed date go up and down, including null',
    () async {
      final otherDb = AppDatabase(NativeDatabase.memory());
      final otherOwner = ActiveOwner('user-a');
      final otherService = ProjectSyncService(otherDb, otherOwner, remote);
      addTearDown(() async {
        await otherOwner.close();
        await otherDb.close();
      });
      final now = DateTime.utc(2026, 12, 7, 8);
      await db
          .into(db.events)
          .insert(
            EventsCompanion.insert(
              id: 'e',
              userId: const Value('user-a'),
              title: 'สอบ',
              eventDate: DateTime(2026, 12, 8),
              startTime: const Duration(hours: 9),
              endTime: const Duration(hours: 12),
              kind: EventKind.onsite,
              reminderMinutes: const Value(60),
              alarm: const Value(true),
              createdAt: now,
              updatedAt: now,
            ),
          );
      await db
          .into(db.subscriptions)
          .insert(
            SubscriptionsCompanion.insert(
              id: 's',
              userId: const Value('user-a'),
              name: 'Spotify',
              category: SubCategory.music,
              billingCycle: BillingCycle.monthly,
              price: 149,
              nextBillingDate: DateTime(2027, 1, 5),
              autoRenew: const Value(false),
              status: SubscriptionStatus.active,
              reminderDays: const Value(3),
              lastBilledDate: Value(DateTime(2026, 12, 5)),
              createdAt: now,
              updatedAt: now,
            ),
          );

      await service.syncNow();
      final cloudEvent = remote.cloud[SyncTable.events]!.single;
      expect(cloudEvent.reminderMinutes, 60);
      expect(cloudEvent.alarm, isTrue);
      final cloudSub = remote.cloud[SyncTable.subscriptions]!.single;
      expect(cloudSub.reminderDays, 3);
      expect(cloudSub.lastBilledDate, DateTime(2026, 12, 5));

      await otherService.syncNow();
      final otherEvent = await otherDb.select(otherDb.events).getSingle();
      expect(otherEvent.reminderMinutes, 60);
      expect(otherEvent.alarm, isTrue);
      final otherSub = await otherDb.select(otherDb.subscriptions).getSingle();
      expect(otherSub.reminderDays, 3);
      expect(otherSub.lastBilledDate, DateTime(2026, 12, 5));

      final later = now.add(const Duration(minutes: 1));
      await (db.update(db.events)..where((e) => e.id.equals('e'))).write(
        EventsCompanion(
          reminderMinutes: const Value(null),
          alarm: const Value(false),
          updatedAt: Value(later),
          syncPending: const Value(true),
        ),
      );
      await (db.update(db.subscriptions)..where((s) => s.id.equals('s'))).write(
        SubscriptionsCompanion(
          reminderDays: const Value(null),
          lastBilledDate: const Value(null),
          updatedAt: Value(later),
          syncPending: const Value(true),
        ),
      );
      await service.syncNow();
      await otherService.syncNow();

      final clearedEvent = await otherDb.select(otherDb.events).getSingle();
      expect(
        clearedEvent.reminderMinutes,
        isNull,
        reason: 'ไม่เตือนต้องตามไปเป็น null ไม่ใช่ค่าตั้งต้นของคอลัมน์',
      );
      expect(clearedEvent.alarm, isFalse);
      final clearedSub = await otherDb
          .select(otherDb.subscriptions)
          .getSingle();
      expect(clearedSub.reminderDays, isNull);
      expect(clearedSub.lastBilledDate, isNull);
    },
  );
}
