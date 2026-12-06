import 'package:chronoshifts/core/database/app_database.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated_migrations/schema.dart';

void main() {
  final verifier = SchemaVerifier(GeneratedHelper());

  test('migrates v1 projects to latest without losing data', () async {
    final schema = await verifier.schemaAt(1);
    addTearDown(schema.close);

    schema.rawDatabase.execute('''
      INSERT INTO projects (
        id, name, color, start_date, end_date, created_at, updated_at
      ) VALUES (
        'project-v1', 'Legacy project', '#123456', '2026-01-01', '2026-12-31',
        '2026-01-01T00:00:00.000Z', '2026-01-02T00:00:00.000Z'
      )
    ''');

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(
      db,
      9,
      options: const ValidationOptions(validateDropped: true),
    );

    final projects = await db.select(db.projects).get();
    expect(projects, hasLength(1));
    expect(projects.single.id, 'project-v1');
    expect(projects.single.name, 'Legacy project');
    expect(projects.single.userId, isNull);

    expect(await db.select(db.tasks).get(), isEmpty);
    expect(await db.select(db.events).get(), isEmpty);
    expect(await db.select(db.subscriptions).get(), isEmpty);

    await db.close();
  });

  test('migrates v2 task data and preserves foreign-key behavior', () async {
    final schema = await verifier.schemaAt(2);
    addTearDown(schema.close);

    schema.rawDatabase.execute('''
      INSERT INTO projects (
        id, name, color, start_date, end_date, created_at, updated_at
      ) VALUES (
        'project-v2', 'Project with task', '#654321', NULL, NULL,
        '2026-02-01T00:00:00.000Z', '2026-02-01T00:00:00.000Z'
      )
    ''');
    schema.rawDatabase.execute('''
      INSERT INTO tasks (
        id, project_id, title, done, start_date, end_date, detail, note,
        created_at, updated_at
      ) VALUES (
        'task-v2', 'project-v2', 'Legacy task', 0, '2026-02-02', NULL, '', '',
        '2026-02-01T00:00:00.000Z', '2026-02-01T00:00:00.000Z'
      )
    ''');

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(
      db,
      9,
      options: const ValidationOptions(validateDropped: true),
    );

    final taskBeforeDelete = await db.select(db.tasks).getSingle();
    expect(taskBeforeDelete.id, 'task-v2');
    expect(taskBeforeDelete.projectId, 'project-v2');
    expect(taskBeforeDelete.userId, isNull);

    await db.delete(db.projects).go();

    final taskAfterDelete = await db.select(db.tasks).getSingle();
    expect(taskAfterDelete.id, 'task-v2');
    expect(taskAfterDelete.projectId, isNull);

    await db.close();
  });

  test('migrates v3 event data and keeps its CHECK constraint', () async {
    final schema = await verifier.schemaAt(3);
    addTearDown(schema.close);

    schema.rawDatabase.execute('''
      INSERT INTO projects (
        id, name, color, start_date, end_date, created_at, updated_at
      ) VALUES (
        'project-v3', 'Project with event', '#ABCDEF', NULL, NULL,
        '2026-03-01T00:00:00.000Z', '2026-03-01T00:00:00.000Z'
      )
    ''');
    schema.rawDatabase.execute('''
      INSERT INTO events (
        id, project_id, title, event_date, start_time, end_time, kind,
        meeting_link, travel_minutes, created_at, updated_at
      ) VALUES (
        'event-v3', 'project-v3', 'Legacy event', '2026-03-10', '09:00', '10:00',
        'online', '', 30,
        '2026-03-01T00:00:00.000Z', '2026-03-01T00:00:00.000Z'
      )
    ''');

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(
      db,
      9,
      options: const ValidationOptions(validateDropped: true),
    );

    final event = await db.select(db.events).getSingle();
    expect(event.id, 'event-v3');
    expect(event.projectId, 'project-v3');
    expect(event.userId, isNull);
    expect(event.startTime, const Duration(hours: 9));
    expect(event.endTime, const Duration(hours: 10));
    // v9 เพิ่มคอลัมน์ให้ตารางที่มีอยู่ตั้งแต่ v3 แถวเดิมได้ค่าตั้งต้น
    expect(event.reminderMinutes, 15);
    expect(event.alarm, isFalse);

    expect(
      () => schema.rawDatabase.execute('''
        INSERT INTO events (
          id, project_id, title, event_date, start_time, end_time, kind,
          meeting_link, travel_minutes, created_at, updated_at
        ) VALUES (
          'invalid-event', NULL, 'Invalid event', '2026-03-11', '11:00', '10:00',
          'online', '', 30,
          '2026-03-01T00:00:00.000Z', '2026-03-01T00:00:00.000Z'
        )
      '''),
      throwsA(isA<Exception>()),
    );

    await db.close();
  });

  test(
    'migrates v4 to latest, preserves events, and creates the date index',
    () async {
      final schema = await verifier.schemaAt(4);
      addTearDown(schema.close);

      schema.rawDatabase.execute('''
      INSERT INTO projects (
        id, name, color, start_date, end_date, created_at, updated_at
      ) VALUES (
        'project-v4', 'Project before index', '#112233', NULL, NULL,
        '2026-04-01T00:00:00.000Z', '2026-04-01T00:00:00.000Z'
      )
    ''');
      schema.rawDatabase.execute('''
      INSERT INTO events (
        id, project_id, title, event_date, start_time, end_time, kind,
        meeting_link, travel_minutes, created_at, updated_at
      ) VALUES
        (
          'event-v4-late', 'project-v4', 'Late event', '2026-04-10', '14:00', '15:00',
          'online', '', 30,
          '2026-04-01T02:00:00.000Z', '2026-04-01T02:00:00.000Z'
        ),
        (
          'event-v4-early', 'project-v4', 'Early event', '2026-04-10', '09:00', '10:00',
          'online', '', 30,
          '2026-04-01T01:00:00.000Z', '2026-04-01T01:00:00.000Z'
        )
    ''');

      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(
        db,
        9,
        options: const ValidationOptions(validateDropped: true),
      );

      final orderedEventIds = schema.rawDatabase
          .select('''
          SELECT id
          FROM events
          WHERE event_date = '2026-04-10'
          ORDER BY start_time, created_at
        ''')
          .map((row) => row['id'])
          .toList();
      expect(orderedEventIds, ['event-v4-early', 'event-v4-late']);

      final indexRows = schema.rawDatabase.select('''
      SELECT name
      FROM sqlite_master
      WHERE type = 'index' AND name = 'events_date_start_created_idx'
    ''');
      expect(indexRows, hasLength(1));

      final indexColumns = schema.rawDatabase
          .select("PRAGMA index_info('events_date_start_created_idx')")
          .map((row) => row['name'])
          .toList();
      expect(indexColumns, ['event_date', 'start_time', 'created_at']);

      await db.close();
    },
  );

  test('migrates v5 data into Guest ownership across all tables', () async {
    final schema = await verifier.schemaAt(5);
    addTearDown(schema.close);

    schema.rawDatabase.execute('''
      INSERT INTO projects (
        id, name, color, start_date, end_date, created_at, updated_at
      ) VALUES (
        'project-v5', 'Owned later', '#445566', NULL, NULL,
        '2026-05-01T00:00:00.000Z', '2026-05-01T00:00:00.000Z'
      )
    ''');
    schema.rawDatabase.execute('''
      INSERT INTO tasks (
        id, project_id, title, done, start_date, end_date, detail, note,
        created_at, updated_at
      ) VALUES (
        'task-v5', 'project-v5', 'Legacy task', 0, NULL, NULL, '', '',
        '2026-05-01T00:00:00.000Z', '2026-05-01T00:00:00.000Z'
      )
    ''');
    schema.rawDatabase.execute('''
      INSERT INTO events (
        id, project_id, title, event_date, start_time, end_time, kind,
        meeting_link, travel_minutes, created_at, updated_at
      ) VALUES (
        'event-v5', 'project-v5', 'Legacy event', '2026-05-02', '09:00', '10:00',
        'online', '', 30,
        '2026-05-01T00:00:00.000Z', '2026-05-01T00:00:00.000Z'
      )
    ''');
    schema.rawDatabase.execute('''
      INSERT INTO subscriptions (
        id, name, category, billing_cycle, price, currency, next_billing_date,
        payment, account, auto_renew, note, status, created_at, updated_at
      ) VALUES (
        'sub-v5', 'Legacy sub', 'other', 'monthly', 99, 'THB', '2026-05-03',
        '', '', 1, '', 'active',
        '2026-05-01T00:00:00.000Z', '2026-05-01T00:00:00.000Z'
      )
    ''');

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(
      db,
      9,
      options: const ValidationOptions(validateDropped: true),
    );

    expect((await db.select(db.projects).getSingle()).userId, isNull);
    expect((await db.select(db.tasks).getSingle()).userId, isNull);
    expect((await db.select(db.events).getSingle()).userId, isNull);
    final subscription = await db.select(db.subscriptions).getSingle();
    expect(subscription.userId, isNull);
    // v9 เพิ่มคอลัมน์ให้ตารางที่มีอยู่ตั้งแต่ v4 แถวเดิมได้ค่าตั้งต้น
    expect(subscription.reminderDays, 1);
    expect(subscription.lastBilledDate, isNull);

    await db.close();
  });
  test(
    'migrates v6 rows with tombstones, pending ownership, and cursors',
    () async {
      final schema = await verifier.schemaAt(6);
      addTearDown(schema.close);

      schema.rawDatabase.execute('''
      INSERT INTO projects (
        id, user_id, name, color, start_date, end_date, created_at, updated_at
      ) VALUES
        ('guest-project', NULL, 'Guest', '#111111', NULL, NULL,
         '2026-06-01T00:00:00.000Z', '2026-06-01T00:00:00.000Z'),
        ('user-project', 'user-a', 'User', '#222222', NULL, NULL,
         '2026-06-01T00:00:00.000Z', '2026-06-01T00:00:00.000Z')
    ''');
      schema.rawDatabase.execute('''
      INSERT INTO tasks (
        id, user_id, project_id, title, done, start_date, end_date, detail, note,
        created_at, updated_at
      ) VALUES
        ('guest-task', NULL, 'guest-project', 'Guest task', 0, NULL, NULL, '', '',
         '2026-06-01T00:00:00.000Z', '2026-06-01T00:00:00.000Z'),
        ('user-task', 'user-a', 'user-project', 'User task', 0, NULL, NULL, '', '',
         '2026-06-01T00:00:00.000Z', '2026-06-01T00:00:00.000Z')
    ''');
      schema.rawDatabase.execute('''
      INSERT INTO events (
        id, user_id, project_id, title, event_date, start_time, end_time, kind,
        meeting_link, travel_minutes, created_at, updated_at
      ) VALUES
        ('guest-event', NULL, 'guest-project', 'Guest event', '2026-06-02',
         '09:00', '10:00', 'online', '', 30,
         '2026-06-01T00:00:00.000Z', '2026-06-01T00:00:00.000Z'),
        ('user-event', 'user-a', 'user-project', 'User event', '2026-06-02',
         '10:00', '11:00', 'online', '', 30,
         '2026-06-01T00:00:00.000Z', '2026-06-01T00:00:00.000Z')
    ''');
      schema.rawDatabase.execute('''
      INSERT INTO subscriptions (
        id, user_id, name, category, billing_cycle, price, currency,
        next_billing_date, payment, account, auto_renew, note, status,
        created_at, updated_at
      ) VALUES
        ('guest-sub', NULL, 'Guest sub', 'other', 'monthly', 99, 'THB',
         '2026-06-03', '', '', 1, '', 'active',
         '2026-06-01T00:00:00.000Z', '2026-06-01T00:00:00.000Z'),
        ('user-sub', 'user-a', 'User sub', 'other', 'monthly', 199, 'THB',
         '2026-06-03', '', '', 1, '', 'active',
         '2026-06-01T00:00:00.000Z', '2026-06-01T00:00:00.000Z')
    ''');

      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(
        db,
        9,
        options: const ValidationOptions(validateDropped: true),
      );

      for (final table in ['projects', 'tasks', 'events', 'subscriptions']) {
        final rows = schema.rawDatabase.select(
          'SELECT user_id, deleted_at, sync_pending FROM $table ORDER BY id',
        );
        expect(rows, hasLength(2));
        for (final row in rows) {
          expect(row['deleted_at'], isNull);
          expect(row['sync_pending'], row['user_id'] == null ? 0 : 1);
        }
      }

      expect(await db.select(db.syncPullCursors).get(), isEmpty);
      await db
          .into(db.syncPullCursors)
          .insert(
            SyncPullCursorsCompanion.insert(
              userId: 'user-a',
              syncTable: 'projects',
              cursor: DateTime.utc(2026, 6, 4),
            ),
          );
      expect(
        (await db.select(db.syncPullCursors).getSingle()).userId,
        'user-a',
      );

      await db.close();
    },
  );

  test(
    'migrates v7 subscriptions to latest without a Service icon and keeps the '
    'rest',
    () async {
      final schema = await verifier.schemaAt(7);
      addTearDown(schema.close);

      schema.rawDatabase.execute('''
      INSERT INTO subscriptions (
        id, user_id, name, category, billing_cycle, price, currency,
        next_billing_date, payment, account, auto_renew, note, status,
        created_at, updated_at, deleted_at, sync_pending
      ) VALUES
        ('guest-sub', NULL, 'Netflix', 'entertain', 'monthly', 419, 'THB',
         '2026-07-03', 'card', 'me@example.com', 1, 'shared', 'active',
         '2026-07-01T00:00:00.000Z', '2026-07-02T00:00:00.000Z', NULL, 0),
        ('synced-sub', 'user-a', 'Spotify', 'music', 'yearly', 1290.5, 'THB',
         '2027-01-15', '', '', 0, '', 'cancelled',
         '2026-07-01T00:00:00.000Z', '2026-07-02T00:00:00.000Z', NULL, 0),
        ('deleted-sub', 'user-a', 'Old', 'other', 'daily', 0, 'THB',
         '2026-07-03', '', '', 1, '', 'active',
         '2026-07-01T00:00:00.000Z', '2026-07-02T00:00:00.000Z',
         '2026-07-03T00:00:00.000Z', 1)
    ''');

      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(
        db,
        9,
        options: const ValidationOptions(validateDropped: true),
      );

      final rows = schema.rawDatabase.select(
        'SELECT * FROM subscriptions ORDER BY id',
      );
      expect(rows.map((row) => row['id']), [
        'deleted-sub',
        'guest-sub',
        'synced-sub',
      ]);
      for (final row in rows) {
        expect(row['icon'], isNull);
      }
      // ไม่ตั้ง sync_pending ใหม่ — ค่าบน cloud ก็ยังเป็น null ไม่มีอะไรต้องส่ง
      expect(rows.map((row) => row['sync_pending']), [1, 0, 0]);

      final guest = rows[1];
      expect(guest['user_id'], isNull);
      expect(guest['name'], 'Netflix');
      expect(guest['category'], 'entertain');
      expect(guest['billing_cycle'], 'monthly');
      expect(guest['price'], 419);
      expect(guest['next_billing_date'], '2026-07-03');
      expect(guest['payment'], 'card');
      expect(guest['account'], 'me@example.com');
      expect(guest['auto_renew'], 1);
      expect(guest['note'], 'shared');
      expect(guest['status'], 'active');
      expect(guest['updated_at'], '2026-07-02T00:00:00.000Z');

      final synced = rows[2];
      expect(synced['user_id'], 'user-a');
      expect(synced['price'], 1290.5);
      expect(synced['status'], 'cancelled');
      expect(rows[0]['deleted_at'], '2026-07-03T00:00:00.000Z');

      await (db.update(db.subscriptions)
            ..where((s) => s.id.equals('guest-sub')))
          .write(const SubscriptionsCompanion(icon: Value('netflix')));
      expect(
        (await (db.select(
          db.subscriptions,
        )..where((s) => s.id.equals('guest-sub'))).getSingle()).icon,
        'netflix',
      );

      await db.close();
    },
  );

  test(
    'migrates v8 events and subscriptions to v9 with reminder defaults and '
    'keeps every field and sync_pending',
    () async {
      final schema = await verifier.schemaAt(8);
      addTearDown(schema.close);

      schema.rawDatabase.execute('''
      INSERT INTO projects (
        id, user_id, name, color, start_date, end_date, created_at, updated_at,
        deleted_at, sync_pending
      ) VALUES
        ('guest-project', NULL, 'Guest', '#111111', NULL, NULL,
         '2026-08-01T00:00:00.000Z', '2026-08-01T00:00:00.000Z', NULL, 0)
    ''');
      schema.rawDatabase.execute('''
      INSERT INTO events (
        id, user_id, project_id, title, event_date, start_time, end_time, kind,
        meeting_link, travel_minutes, created_at, updated_at, deleted_at,
        sync_pending
      ) VALUES
        ('guest-event', NULL, 'guest-project', 'Guest onsite', '2026-08-02',
         '09:00', '10:30', 'onsite', '', 45,
         '2026-08-01T00:00:00.000Z', '2026-08-01T01:00:00.000Z', NULL, 0),
        ('synced-event', 'user-a', NULL, 'User online', '2026-08-03',
         '13:00', '14:00', 'online', 'meet.google.com/abc-defg-hij', 30,
         '2026-08-01T00:00:00.000Z', '2026-08-01T02:00:00.000Z', NULL, 0),
        ('deleted-event', 'user-a', NULL, 'Gone', '2026-08-04',
         '08:00', '08:30', 'online', '', 30,
         '2026-08-01T00:00:00.000Z', '2026-08-01T03:00:00.000Z',
         '2026-08-01T03:00:00.000Z', 1)
    ''');
      schema.rawDatabase.execute('''
      INSERT INTO subscriptions (
        id, user_id, name, category, billing_cycle, price, currency,
        next_billing_date, payment, account, auto_renew, note, status,
        created_at, updated_at, deleted_at, sync_pending, icon
      ) VALUES
        ('guest-sub', NULL, 'Netflix', 'entertain', 'monthly', 419, 'THB',
         '2026-08-05', 'card', 'me@example.com', 1, 'shared', 'active',
         '2026-08-01T00:00:00.000Z', '2026-08-01T01:00:00.000Z', NULL, 0,
         'netflix'),
        ('synced-sub', 'user-a', 'Spotify', 'music', 'yearly', 1290.5, 'THB',
         '2027-01-15', '', '', 0, '', 'cancelled',
         '2026-08-01T00:00:00.000Z', '2026-08-01T02:00:00.000Z', NULL, 0,
         NULL),
        ('deleted-sub', 'user-a', 'Old', 'other', 'daily', 0, 'THB',
         '2026-08-03', '', '', 1, '', 'active',
         '2026-08-01T00:00:00.000Z', '2026-08-01T03:00:00.000Z',
         '2026-08-01T03:00:00.000Z', 1, NULL)
    ''');

      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(
        db,
        9,
        options: const ValidationOptions(validateDropped: true),
      );

      final events = schema.rawDatabase.select(
        'SELECT * FROM events ORDER BY id',
      );
      expect(events.map((row) => row['id']), [
        'deleted-event',
        'guest-event',
        'synced-event',
      ]);
      for (final row in events) {
        expect(row['reminder_minutes'], 15);
        expect(row['alarm'], 0);
      }
      // ไม่ตั้ง sync_pending ใหม่ — migration ฝั่ง cloud ให้ค่าตั้งต้นเดียวกัน
      expect(events.map((row) => row['sync_pending']), [1, 0, 0]);

      final guestEvent = events[1];
      expect(guestEvent['user_id'], isNull);
      expect(guestEvent['project_id'], 'guest-project');
      expect(guestEvent['title'], 'Guest onsite');
      expect(guestEvent['event_date'], '2026-08-02');
      expect(guestEvent['start_time'], '09:00');
      expect(guestEvent['end_time'], '10:30');
      expect(guestEvent['kind'], 'onsite');
      expect(guestEvent['travel_minutes'], 45);
      expect(guestEvent['updated_at'], '2026-08-01T01:00:00.000Z');
      final syncedEvent = events[2];
      expect(syncedEvent['user_id'], 'user-a');
      expect(syncedEvent['meeting_link'], 'meet.google.com/abc-defg-hij');
      expect(events[0]['deleted_at'], '2026-08-01T03:00:00.000Z');

      final subscriptions = schema.rawDatabase.select(
        'SELECT * FROM subscriptions ORDER BY id',
      );
      expect(subscriptions.map((row) => row['id']), [
        'deleted-sub',
        'guest-sub',
        'synced-sub',
      ]);
      for (final row in subscriptions) {
        expect(row['reminder_days'], 1);
        expect(row['last_billed_date'], isNull);
      }
      expect(subscriptions.map((row) => row['sync_pending']), [1, 0, 0]);

      final guestSub = subscriptions[1];
      expect(guestSub['user_id'], isNull);
      expect(guestSub['name'], 'Netflix');
      expect(guestSub['price'], 419);
      expect(guestSub['next_billing_date'], '2026-08-05');
      expect(guestSub['payment'], 'card');
      expect(guestSub['account'], 'me@example.com');
      expect(guestSub['auto_renew'], 1);
      expect(guestSub['note'], 'shared');
      expect(guestSub['icon'], 'netflix');
      expect(guestSub['updated_at'], '2026-08-01T01:00:00.000Z');
      final syncedSub = subscriptions[2];
      expect(syncedSub['user_id'], 'user-a');
      expect(syncedSub['price'], 1290.5);
      expect(syncedSub['status'], 'cancelled');
      expect(subscriptions[0]['deleted_at'], '2026-08-01T03:00:00.000Z');

      // คอลัมน์ใหม่เขียนค่าว่างและวันที่ได้ตามชนิด
      await (db.update(db.events)..where((e) => e.id.equals('guest-event')))
          .write(
            const EventsCompanion(
              reminderMinutes: Value(null),
              alarm: Value(true),
            ),
          );
      await (db.update(db.subscriptions)
            ..where((s) => s.id.equals('guest-sub')))
          .write(
            SubscriptionsCompanion(
              reminderDays: const Value(null),
              lastBilledDate: Value(DateTime(2026, 8, 5)),
            ),
          );
      final event = await (db.select(
        db.events,
      )..where((e) => e.id.equals('guest-event'))).getSingle();
      expect(event.reminderMinutes, isNull);
      expect(event.alarm, isTrue);
      final subscription = await (db.select(
        db.subscriptions,
      )..where((s) => s.id.equals('guest-sub'))).getSingle();
      expect(subscription.reminderDays, isNull);
      expect(subscription.lastBilledDate, DateTime(2026, 8, 5));
      expect(
        schema.rawDatabase
            .select(
              'SELECT last_billed_date FROM subscriptions '
              "WHERE id = 'guest-sub'",
            )
            .single['last_billed_date'],
        '2026-08-05',
      );

      await db.close();
    },
  );
}
