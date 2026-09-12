import 'package:chronoshifts/core/database/app_database.dart';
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
      4,
      options: const ValidationOptions(validateDropped: true),
    );

    final projects = await db.select(db.projects).get();
    expect(projects, hasLength(1));
    expect(projects.single.id, 'project-v1');
    expect(projects.single.name, 'Legacy project');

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
      4,
      options: const ValidationOptions(validateDropped: true),
    );

    final taskBeforeDelete = await db.select(db.tasks).getSingle();
    expect(taskBeforeDelete.id, 'task-v2');
    expect(taskBeforeDelete.projectId, 'project-v2');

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
      4,
      options: const ValidationOptions(validateDropped: true),
    );

    final event = await db.select(db.events).getSingle();
    expect(event.id, 'event-v3');
    expect(event.projectId, 'project-v3');
    expect(event.startTime, const Duration(hours: 9));
    expect(event.endTime, const Duration(hours: 10));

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
}
