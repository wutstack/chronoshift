import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/sync/data/project_sync_service.dart';
import 'package:chronoshifts/features/sync/domain/sync_remote.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeServer {
  final rows = <String, SyncProject>{};
  DateTime tick = DateTime.utc(2026);
}

class _FakeRemote implements SyncRemote {
  _FakeRemote(this.server, this.userId);

  final _FakeServer server;
  final String userId;
  Future<void> Function(SyncProject row)? onPush;

  @override
  Future<List<SyncPushOutcome>> push(
    SyncTable table,
    List<SyncProject> rows,
  ) async {
    if (table != SyncTable.projects) return const [];
    final result = <SyncPushOutcome>[];
    for (final row in rows) {
      await onPush?.call(row);
      if (row.userId != userId) {
        result.add(SyncPushOutcome.rejected(row.id, 'wrong owner'));
        continue;
      }
      final current = server.rows[row.id];
      if (current == null || row.updatedAt.isAfter(current.updatedAt)) {
        server.tick = server.tick.add(const Duration(milliseconds: 1));
        server.rows[row.id] = row.copyWith(serverUpdatedAt: server.tick);
      }
      result.add(SyncPushOutcome.accepted(row.id));
    }
    return result;
  }

  @override
  Future<SyncPullPage> pullSince(SyncTable table, DateTime? cursor) async {
    if (table != SyncTable.projects) {
      return const SyncPullPage(projects: [], hasMore: false);
    }
    final overlap = cursor?.subtract(const Duration(seconds: 2));
    final rows =
        server.rows.values
            .where(
              (row) =>
                  row.userId == userId &&
                  (overlap == null || row.serverUpdatedAt!.isAfter(overlap)),
            )
            .toList()
          ..sort(
            (a, b) => a.serverUpdatedAt!.compareTo(b.serverUpdatedAt!),
          );
    var next = cursor;
    for (final row in rows) {
      if (next == null || row.serverUpdatedAt!.isAfter(next)) {
        next = row.serverUpdatedAt;
      }
    }
    return SyncPullPage(projects: rows, nextCursor: next, hasMore: false);
  }
}

Future<void> _insert(
  AppDatabase db, {
  required String id,
  required String? userId,
  required String name,
  required DateTime updatedAt,
  bool pending = true,
  DateTime? deletedAt,
}) async {
  await db
      .into(db.projects)
      .insert(
        ProjectsCompanion.insert(
          id: id,
          userId: Value(userId),
          name: name,
          color: 'green',
          createdAt: updatedAt,
          updatedAt: updatedAt,
          deletedAt: Value(deletedAt),
          syncPending: Value(pending),
        ),
      );
}

Future<ProjectRow?> _row(AppDatabase db, String id) =>
    (db.select(db.projects)..where((p) => p.id.equals(id))).getSingleOrNull();

void main() {
  late AppDatabase deviceA;
  late AppDatabase deviceB;
  late ActiveOwner ownerA;
  late ActiveOwner ownerB;
  late _FakeServer server;
  late _FakeRemote remoteA;
  late _FakeRemote remoteB;
  late ProjectSyncService syncA;
  late ProjectSyncService syncB;

  setUp(() {
    deviceA = AppDatabase(NativeDatabase.memory());
    deviceB = AppDatabase(NativeDatabase.memory());
    ownerA = ActiveOwner('user-a');
    ownerB = ActiveOwner('user-a');
    server = _FakeServer();
    remoteA = _FakeRemote(server, 'user-a');
    remoteB = _FakeRemote(server, 'user-a');
    syncA = ProjectSyncService(deviceA, ownerA, remoteA);
    syncB = ProjectSyncService(deviceB, ownerB, remoteB);
  });

  tearDown(() async {
    await ownerA.close();
    await ownerB.close();
    await deviceA.close();
    await deviceB.close();
  });

  test(
    'two devices create, edit and tombstone Project through one remote',
    () async {
      final t1 = DateTime.utc(2026, 1, 2);
      await _insert(
        deviceA,
        id: 'p1',
        userId: 'user-a',
        name: 'A',
        updatedAt: t1,
      );

      await syncA.syncNow();
      await syncB.syncNow();
      expect((await _row(deviceB, 'p1'))!.name, 'A');
      expect((await _row(deviceA, 'p1'))!.syncPending, isFalse);

      final t2 = t1.add(const Duration(hours: 1));
      await (deviceB.update(
        deviceB.projects,
      )..where((p) => p.id.equals('p1'))).write(
        ProjectsCompanion(
          name: const Value('B newer'),
          updatedAt: Value(t2),
          syncPending: const Value(true),
        ),
      );
      await syncB.syncNow();
      await syncA.syncNow();
      expect((await _row(deviceA, 'p1'))!.name, 'B newer');

      final t3 = t2.add(const Duration(hours: 1));
      await (deviceA.update(
        deviceA.projects,
      )..where((p) => p.id.equals('p1'))).write(
        ProjectsCompanion(
          deletedAt: Value(t3),
          updatedAt: Value(t3),
          syncPending: const Value(true),
        ),
      );
      await syncA.syncNow();
      await syncB.syncNow();
      expect((await _row(deviceB, 'p1'))!.deletedAt, t3);
    },
  );

  test(
    'LWW keeps newer edit when older edit or delete arrives later',
    () async {
      final newer = DateTime.utc(2026, 2, 2);
      final older = newer.subtract(const Duration(days: 1));
      await _insert(
        deviceA,
        id: 'p1',
        userId: 'user-a',
        name: 'new',
        updatedAt: newer,
      );
      await _insert(
        deviceB,
        id: 'p1',
        userId: 'user-a',
        name: 'old',
        updatedAt: older,
        deletedAt: older,
      );

      await syncA.syncNow();
      await syncB.syncNow();

      expect(server.rows['p1']!.name, 'new');
      expect(server.rows['p1']!.deletedAt, isNull);
      expect((await _row(deviceB, 'p1'))!.name, 'new');
      expect((await _row(deviceB, 'p1'))!.deletedAt, isNull);
    },
  );

  test(
    'first sync merges local and cloud Projects without name dedupe',
    () async {
      final now = DateTime.utc(2026, 3);
      await _insert(
        deviceA,
        id: 'cloud',
        userId: 'user-a',
        name: 'same',
        updatedAt: now,
      );
      await syncA.syncNow();
      await _insert(
        deviceB,
        id: 'local',
        userId: 'user-a',
        name: 'same',
        updatedAt: now.add(const Duration(seconds: 1)),
      );

      await syncB.syncNow();

      expect(await _row(deviceB, 'cloud'), isNotNull);
      expect(await _row(deviceB, 'local'), isNotNull);
    },
  );

  test('edit during push stays pending', () async {
    final now = DateTime.utc(2026, 4);
    await _insert(
      deviceA,
      id: 'p1',
      userId: 'user-a',
      name: 'before',
      updatedAt: now,
    );
    remoteA.onPush = (row) async {
      await (deviceA.update(
        deviceA.projects,
      )..where((p) => p.id.equals(row.id))).write(
        ProjectsCompanion(
          name: const Value('during'),
          updatedAt: Value(now.add(const Duration(seconds: 1))),
          syncPending: const Value(true),
        ),
      );
    };

    await syncA.syncNow();

    expect((await _row(deviceA, 'p1'))!.syncPending, isTrue);
    expect((await _row(deviceA, 'p1'))!.name, 'during');
  });

  test(
    'Guest and other local User rows never upload or get reassigned',
    () async {
      final now = DateTime.utc(2026, 5);
      await _insert(
        deviceA,
        id: 'guest',
        userId: null,
        name: 'guest',
        updatedAt: now,
      );
      await _insert(
        deviceA,
        id: 'other',
        userId: 'user-b',
        name: 'other',
        updatedAt: now,
      );
      await _insert(
        deviceA,
        id: 'mine',
        userId: 'user-a',
        name: 'mine',
        updatedAt: now,
      );

      await syncA.syncNow();

      expect(server.rows.keys, ['mine']);

      server.tick = server.tick.add(const Duration(seconds: 1));
      server.rows['other'] = SyncProject(
        id: 'other',
        userId: 'user-a',
        name: 'remote collision',
        color: 'green',
        createdAt: now,
        updatedAt: now.add(const Duration(seconds: 2)),
        serverUpdatedAt: server.tick,
      );
      final result = await syncA.syncNow();
      expect(result.skippedOwner, greaterThan(0));
      expect((await _row(deviceA, 'other'))!.userId, 'user-b');
    },
  );

  test('Guest sync is a no-op', () async {
    ownerA.setUserId(null);
    await _insert(
      deviceA,
      id: 'guest',
      userId: null,
      name: 'guest',
      updatedAt: DateTime.utc(2026, 6),
    );

    await syncA.syncNow();

    expect(server.rows, isEmpty);
    expect((await _row(deviceA, 'guest'))!.syncPending, isTrue);
  });

  test('server cursor, not client clock, finds later server changes', () async {
    final fastClock = DateTime.utc(2099);
    await _insert(
      deviceA,
      id: 'fast',
      userId: 'user-a',
      name: 'fast clock',
      updatedAt: fastClock,
    );
    await syncA.syncNow();

    final normalClock = DateTime.utc(2026, 7);
    server.tick = server.tick.add(const Duration(seconds: 1));
    server.rows['normal'] = SyncProject(
      id: 'normal',
      userId: 'user-a',
      name: 'normal clock',
      color: 'green',
      createdAt: normalClock,
      updatedAt: normalClock,
      serverUpdatedAt: server.tick,
    );

    await syncA.syncNow();

    expect(await _row(deviceA, 'normal'), isNotNull);
  });

  test(
    'owner change during push stops before clearing pending or pulling',
    () async {
      final now = DateTime.utc(2026, 8);
      await _insert(
        deviceA,
        id: 'p1',
        userId: 'user-a',
        name: 'local',
        updatedAt: now,
      );
      remoteA.onPush = (_) async => ownerA.setUserId(null);

      await syncA.syncNow();

      expect((await _row(deviceA, 'p1'))!.syncPending, isTrue);
      expect(ownerA.userId, isNull);
    },
  );

  test('network failure propagates without changing active owner', () async {
    final remote = _ThrowingRemote();
    final service = ProjectSyncService(deviceA, ownerA, remote);
    await _insert(
      deviceA,
      id: 'p1',
      userId: 'user-a',
      name: 'local',
      updatedAt: DateTime.utc(2026, 8),
    );

    await expectLater(service.syncNow(), throwsException);
    expect(ownerA.userId, 'user-a');
  });
}

class _ThrowingRemote implements SyncRemote {
  @override
  Future<SyncPullPage> pullSince(SyncTable table, DateTime? cursor) =>
      throw Exception('offline');

  @override
  Future<List<SyncPushOutcome>> push(
    SyncTable table,
    List<SyncProject> rows,
  ) => throw Exception('offline');
}
