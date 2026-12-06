import 'dart:convert';

import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/export/data/drift_export_repository.dart';
import 'package:chronoshifts/features/export/domain/repositories/export_repository.dart';
import 'package:chronoshifts/features/import/data/drift_import_repository.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sync/domain/sync_write_notifier.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'round-trip export imports all rows into the active User dataset',
    () async {
      final sourceDb = AppDatabase(NativeDatabase.memory());
      final sourceOwner = ActiveOwner('source-user');

      final created = DateTime.utc(2026, 9, 1, 1);
      final updated = DateTime.utc(2026, 9, 2, 2);
      await sourceDb
          .into(sourceDb.projects)
          .insert(
            ProjectsCompanion.insert(
              id: _uuid('project-1'),
              userId: const Value('source-user'),
              name: 'Project 1',
              color: '#112233',
              createdAt: created,
              updatedAt: updated,
              syncPending: const Value(false),
            ),
          );
      await sourceDb
          .into(sourceDb.tasks)
          .insert(
            TasksCompanion.insert(
              id: _uuid('task-1'),
              userId: const Value('source-user'),
              projectId: Value(_uuid('project-1')),
              title: 'Task 1',
              createdAt: created,
              updatedAt: updated,
              syncPending: const Value(false),
            ),
          );
      await sourceDb
          .into(sourceDb.events)
          .insert(
            EventsCompanion.insert(
              id: _uuid('event-1'),
              userId: const Value('source-user'),
              projectId: Value(_uuid('project-1')),
              title: 'Event 1',
              eventDate: DateTime(2026, 9, 3),
              startTime: const Duration(hours: 9),
              endTime: const Duration(hours: 10),
              kind: EventKind.online,
              createdAt: created,
              updatedAt: updated,
              syncPending: const Value(false),
            ),
          );
      await sourceDb
          .into(sourceDb.subscriptions)
          .insert(
            SubscriptionsCompanion.insert(
              id: _uuid('sub-1'),
              userId: const Value('source-user'),
              name: 'Sub 1',
              category: SubCategory.work,
              billingCycle: BillingCycle.monthly,
              price: 199,
              nextBillingDate: DateTime(2026, 10),
              status: SubscriptionStatus.active,
              icon: const Value('notion'),
              createdAt: created,
              updatedAt: updated,
              syncPending: const Value(false),
            ),
          );

      final json = await DriftExportRepository(
        sourceDb,
        sourceOwner,
      ).exportJson();
      await sourceOwner.close();
      await sourceDb.close();

      final targetDb = AppDatabase(NativeDatabase.memory());
      final targetOwner = ActiveOwner('target-user');
      final writes = SyncWriteNotifier();
      addTearDown(writes.close);
      addTearDown(targetOwner.close);
      addTearDown(targetDb.close);

      final notifiedOwner = writes.writes.first;
      final result = await DriftImportRepository(
        targetDb,
        targetOwner,
        syncWrites: writes,
      ).importJson(json);

      expect(result.added, 4);
      expect(result.updated, 0);
      expect(result.skipped, 0);
      expect(await notifiedOwner, 'target-user');

      final projects = await targetDb.select(targetDb.projects).get();
      final tasks = await targetDb.select(targetDb.tasks).get();
      final events = await targetDb.select(targetDb.events).get();
      final subscriptions = await targetDb.select(targetDb.subscriptions).get();

      expect(projects.single.userId, 'target-user');
      expect(tasks.single.userId, 'target-user');
      expect(events.single.userId, 'target-user');
      expect(subscriptions.single.userId, 'target-user');
      expect(subscriptions.single.icon, 'notion');
      expect(tasks.single.projectId, _uuid('project-1'));
      expect(events.single.projectId, _uuid('project-1'));
      expect(
        [
          projects.single.syncPending,
          tasks.single.syncPending,
          events.single.syncPending,
          subscriptions.single.syncPending,
        ],
        everyElement(isTrue),
      );
    },
  );

  test('imports User export into Guest ownership', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final owner = ActiveOwner();
    addTearDown(owner.close);
    addTearDown(db.close);

    final result = await DriftImportRepository(db, owner).importJson(
      jsonEncode(
        _document(
          projects: [
            _project(
              id: _uuid('guest-project'),
              name: 'Imported to Guest',
              updatedAt: '2026-09-02T00:00:00.000Z',
            ),
          ],
        ),
      ),
    );

    expect(result.added, 1);
    final project = await db.select(db.projects).getSingle();
    expect(project.userId, isNull);
    expect(project.syncPending, isTrue);
  });

  test(
    'merges same-owner rows with LWW and counts older rows as skipped',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      final owner = ActiveOwner('user-a');
      addTearDown(owner.close);
      addTearDown(db.close);

      await db
          .into(db.projects)
          .insert(
            ProjectsCompanion.insert(
              id: _uuid('project-newer'),
              userId: const Value('user-a'),
              name: 'Local old value',
              color: '#111111',
              createdAt: DateTime.utc(2026, 9),
              updatedAt: DateTime.utc(2026, 9, 2),
              syncPending: const Value(false),
            ),
          );
      await db
          .into(db.tasks)
          .insert(
            TasksCompanion.insert(
              id: _uuid('task-older'),
              userId: const Value('user-a'),
              title: 'Local wins',
              createdAt: DateTime.utc(2026, 9),
              updatedAt: DateTime.utc(2026, 9, 4),
              syncPending: const Value(false),
            ),
          );

      final result = await DriftImportRepository(db, owner).importJson(
        jsonEncode(
          _document(
            projects: [
              _project(
                id: _uuid('project-newer'),
                name: 'Imported newer value',
                updatedAt: '2026-09-03T00:00:00.000Z',
              ),
            ],
            tasks: [
              _task(
                id: _uuid('task-older'),
                title: 'Imported loses',
                updatedAt: '2026-09-03T00:00:00.000Z',
              ),
            ],
          ),
        ),
      );

      expect(result.added, 0);
      expect(result.updated, 1);
      expect(result.skipped, 1);

      final project = await db.select(db.projects).getSingle();
      final task = await db.select(db.tasks).getSingle();
      expect(project.name, 'Imported newer value');
      expect(project.syncPending, isTrue);
      expect(task.title, 'Local wins');
      expect(task.syncPending, isFalse);
    },
  );

  test(
    'skips ids owned by another identity and imports orphan children '
    'into Inbox',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      final owner = ActiveOwner('user-a');
      addTearDown(owner.close);
      addTearDown(db.close);

      await db
          .into(db.projects)
          .insert(
            ProjectsCompanion.insert(
              id: _uuid('foreign-project'),
              userId: const Value('user-b'),
              name: 'User B project',
              color: '#000000',
              createdAt: DateTime.utc(2026, 9),
              updatedAt: DateTime.utc(2026, 9),
            ),
          );
      await db
          .into(db.tasks)
          .insert(
            TasksCompanion.insert(
              id: _uuid('foreign-task'),
              userId: const Value('user-b'),
              title: 'User B task',
              createdAt: DateTime.utc(2026, 9),
              updatedAt: DateTime.utc(2026, 9),
            ),
          );

      final result = await DriftImportRepository(db, owner).importJson(
        jsonEncode(
          _document(
            projects: [
              _project(
                id: _uuid('foreign-project'),
                name: 'Must not steal project',
                updatedAt: '2026-09-05T00:00:00.000Z',
              ),
            ],
            tasks: [
              _task(
                id: _uuid('foreign-task'),
                title: 'Must not steal task',
                updatedAt: '2026-09-05T00:00:00.000Z',
              ),
              _task(
                id: _uuid('orphan-task'),
                title: 'Inbox task',
                projectId: _uuid('foreign-project'),
                updatedAt: '2026-09-05T00:00:00.000Z',
              ),
            ],
            events: [
              _event(
                id: _uuid('orphan-event'),
                projectId: _uuid('missing-project'),
                updatedAt: '2026-09-05T00:00:00.000Z',
              ),
            ],
          ),
        ),
      );

      expect(result.added, 2);
      expect(result.updated, 0);
      expect(result.skipped, 2);

      final foreignProject = await (db.select(
        db.projects,
      )..where((r) => r.id.equals(_uuid('foreign-project')))).getSingle();
      final foreignTask = await (db.select(
        db.tasks,
      )..where((r) => r.id.equals(_uuid('foreign-task')))).getSingle();
      final orphanTask = await (db.select(
        db.tasks,
      )..where((r) => r.id.equals(_uuid('orphan-task')))).getSingle();
      final orphanEvent = await (db.select(
        db.events,
      )..where((r) => r.id.equals(_uuid('orphan-event')))).getSingle();

      expect(foreignProject.userId, 'user-b');
      expect(foreignProject.name, 'User B project');
      expect(foreignTask.userId, 'user-b');
      expect(foreignTask.title, 'User B task');
      expect(orphanTask.userId, 'user-a');
      expect(orphanTask.projectId, isNull);
      expect(orphanEvent.userId, 'user-a');
      expect(orphanEvent.projectId, isNull);
    },
  );

  test(
    'Guest orphan child imports into Inbox instead of keeping missing id',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      final owner = ActiveOwner();
      addTearDown(owner.close);
      addTearDown(db.close);

      final result = await DriftImportRepository(db, owner).importJson(
        jsonEncode(
          _document(
            tasks: [
              _task(
                id: _uuid('guest-orphan'),
                title: 'Guest Inbox',
                projectId: _uuid('missing-project'),
                updatedAt: '2026-09-05T00:00:00.000Z',
              ),
            ],
          ),
        ),
      );

      expect(result.added, 1);
      final task = await db.select(db.tasks).getSingle();
      expect(task.userId, isNull);
      expect(task.projectId, isNull);
    },
  );

  test('rejects Project and Task date ranges that cannot sync', () async {
    for (final table in ['projects', 'tasks']) {
      final db = AppDatabase(NativeDatabase.memory());
      final owner = ActiveOwner('user-a');
      try {
        final document = table == 'projects'
            ? _document(
                projects: [
                  {
                    ..._project(
                      id: _uuid('bad-project-range'),
                      name: 'Bad project range',
                      updatedAt: '2026-09-05T00:00:00.000Z',
                    ),
                    'start_date': '2026-09-10',
                    'end_date': '2026-09-09',
                  },
                ],
              )
            : _document(
                tasks: [
                  {
                    ..._task(
                      id: _uuid('bad-task-range'),
                      title: 'Bad task range',
                      updatedAt: '2026-09-05T00:00:00.000Z',
                    ),
                    'start_date': '2026-09-10',
                    'end_date': '2026-09-09',
                  },
                ],
              );

        await expectLater(
          DriftImportRepository(db, owner).importJson(jsonEncode(document)),
          throwsA(isA<FormatException>()),
          reason: table,
        );
        expect(await db.select(db.projects).get(), isEmpty, reason: table);
        expect(await db.select(db.tasks).get(), isEmpty, reason: table);
      } finally {
        await owner.close();
        await db.close();
      }
    }
  });

  test(
    'rejects negative event travel minutes before writing anything',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      final owner = ActiveOwner('user-a');
      addTearDown(owner.close);
      addTearDown(db.close);

      final document = _document(
        projects: [
          _project(
            id: _uuid('would-have-been-valid'),
            name: 'Valid project',
            updatedAt: '2026-09-02T00:00:00.000Z',
          ),
        ],
        events: [
          {
            ..._event(
              id: _uuid('bad-travel'),
              updatedAt: '2026-09-02T00:00:00.000Z',
            ),
            'travel_minutes': -1,
          },
        ],
      );

      await expectLater(
        DriftImportRepository(db, owner).importJson(jsonEncode(document)),
        throwsA(isA<FormatException>()),
      );
      expect(await db.select(db.projects).get(), isEmpty);
      expect(await db.select(db.events).get(), isEmpty);
    },
  );

  test('rejects duplicate ids in one table before writing anything', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final owner = ActiveOwner('user-a');
    addTearDown(owner.close);
    addTearDown(db.close);

    final document = _document(
      projects: [
        _project(
          id: _uuid('duplicate-project'),
          name: 'First copy',
          updatedAt: '2026-09-02T00:00:00.000Z',
        ),
        _project(
          id: _uuid('duplicate-project'),
          name: 'Second copy',
          updatedAt: '2026-09-03T00:00:00.000Z',
        ),
      ],
    );

    await expectLater(
      DriftImportRepository(db, owner).importJson(jsonEncode(document)),
      throwsA(isA<FormatException>()),
    );
    expect(await db.select(db.projects).get(), isEmpty);
  });

  test('rejects non-UUID row ids before writing anything', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final owner = ActiveOwner('user-a');
    addTearDown(owner.close);
    addTearDown(db.close);

    final invalid = _project(
      id: _uuid('invalid-id-row'),
      name: 'Invalid id',
      updatedAt: '2026-09-05T00:00:00.000Z',
    )..['id'] = 'not-a-uuid';
    final document = _document(
      projects: [
        _project(
          id: _uuid('would-have-been-valid-before-id'),
          name: 'Valid project',
          updatedAt: '2026-09-02T00:00:00.000Z',
        ),
        invalid,
      ],
    );

    await expectLater(
      DriftImportRepository(db, owner).importJson(jsonEncode(document)),
      throwsA(isA<FormatException>()),
    );
    expect(await db.select(db.projects).get(), isEmpty);
  });

  test(
    'rejects timestamps without an explicit timezone before writing',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      final owner = ActiveOwner('user-a');
      addTearDown(owner.close);
      addTearDown(db.close);

      final invalid = _task(
        id: _uuid('zone-less-task'),
        title: 'Ambiguous timestamp',
        updatedAt: '2026-09-05T10:00:00',
      );
      final document = _document(
        projects: [
          _project(
            id: _uuid('would-have-been-valid-before-time'),
            name: 'Valid project',
            updatedAt: '2026-09-02T00:00:00.000Z',
          ),
        ],
        tasks: [invalid],
      );

      await expectLater(
        DriftImportRepository(db, owner).importJson(jsonEncode(document)),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('updated_at'),
          ),
        ),
      );
      expect(await db.select(db.projects).get(), isEmpty);
      expect(await db.select(db.tasks).get(), isEmpty);
    },
  );

  test('rejects malformed rows before writing anything', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final owner = ActiveOwner('user-a');
    addTearDown(owner.close);
    addTearDown(db.close);

    final document = _document(
      projects: [
        _project(
          id: _uuid('would-have-been-valid'),
          name: 'Valid',
          updatedAt: '2026-09-02T00:00:00.000Z',
        ),
      ],
      tasks: [
        {
          ..._task(
            id: _uuid('bad-task'),
            title: 'Bad',
            updatedAt: '2026-09-02T00:00:00.000Z',
          ),
          'done': 'not-a-bool',
        },
      ],
    );

    expect(
      () => DriftImportRepository(db, owner).importJson(jsonEncode(document)),
      throwsA(isA<FormatException>()),
    );
    expect(await db.select(db.projects).get(), isEmpty);
    expect(await db.select(db.tasks).get(), isEmpty);
  });

  test('rejects unsupported version without changing existing data', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final owner = ActiveOwner('user-a');
    addTearDown(owner.close);
    addTearDown(db.close);

    await db
        .into(db.projects)
        .insert(
          ProjectsCompanion.insert(
            id: _uuid('existing'),
            userId: const Value('user-a'),
            name: 'Existing',
            color: '#123456',
            createdAt: DateTime.utc(2026, 9),
            updatedAt: DateTime.utc(2026, 9),
            syncPending: const Value(false),
          ),
        );
    final document = _document(
      projects: [
        _project(
          id: _uuid('new-row'),
          name: 'Should not import',
          updatedAt: '2026-09-02T00:00:00.000Z',
        ),
      ],
    )..['version'] = 999;

    expect(
      () => DriftImportRepository(db, owner).importJson(jsonEncode(document)),
      throwsA(isA<FormatException>()),
    );

    final rows = await db.select(db.projects).get();
    expect(rows, hasLength(1));
    expect(rows.single.id, _uuid('existing'));
    expect(rows.single.syncPending, isFalse);
  });

  test('rejects wrong format marker before writing anything', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final owner = ActiveOwner('user-a');
    addTearDown(owner.close);
    addTearDown(db.close);

    final document = _document(
      projects: [
        _project(
          id: _uuid('new-row'),
          name: 'Should not import',
          updatedAt: '2026-09-02T00:00:00.000Z',
        ),
      ],
    )..['format'] = 'some-other-format';

    expect(
      () => DriftImportRepository(db, owner).importJson(jsonEncode(document)),
      throwsA(isA<FormatException>()),
    );
    expect(await db.select(db.projects).get(), isEmpty);
  });

  test(
    'rejects Drift constraints before writing any valid earlier row',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      final owner = ActiveOwner('user-a');
      addTearDown(owner.close);
      addTearDown(db.close);

      final invalidEvent =
          _event(
              id: _uuid('bad-event'),
              updatedAt: '2026-09-02T00:00:00.000Z',
            )
            ..['start_time'] = '10:00'
            ..['end_time'] = '09:00';
      final document = _document(
        projects: [
          _project(
            id: _uuid('would-have-been-valid'),
            name: 'Valid project',
            updatedAt: '2026-09-02T00:00:00.000Z',
          ),
        ],
        events: [invalidEvent],
      );

      expect(
        () => DriftImportRepository(db, owner).importJson(jsonEncode(document)),
        throwsA(isA<FormatException>()),
      );
      expect(await db.select(db.projects).get(), isEmpty);
      expect(await db.select(db.events).get(), isEmpty);
    },
  );

  test(
    'rolls back all writes when a later row fails inside transaction',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      final owner = ActiveOwner('user-a');
      addTearDown(owner.close);
      addTearDown(db.close);

      await db.customStatement(
        'CREATE TRIGGER fail_import_task BEFORE INSERT ON tasks '
        "BEGIN SELECT RAISE(ABORT, 'forced import failure'); END",
      );
      final document = _document(
        projects: [
          _project(
            id: _uuid('project-before-failure'),
            name: 'Must roll back',
            updatedAt: '2026-09-02T00:00:00.000Z',
          ),
        ],
        tasks: [
          _task(
            id: _uuid('task-that-fails'),
            title: 'Failure',
            projectId: _uuid('project-before-failure'),
            updatedAt: '2026-09-02T00:00:00.000Z',
          ),
        ],
      );

      await expectLater(
        DriftImportRepository(db, owner).importJson(jsonEncode(document)),
        throwsA(anything),
      );
      expect(await db.select(db.projects).get(), isEmpty);
      expect(await db.select(db.tasks).get(), isEmpty);
    },
  );

  group('Service icon (file versions)', () {
    late AppDatabase db;
    late ActiveOwner owner;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      owner = ActiveOwner('user-a');
    });

    tearDown(() async {
      await owner.close();
      await db.close();
    });

    Future<Map<String, String?>> iconsById() async => {
      for (final row in await db.select(db.subscriptions).get())
        row.id: row.icon,
    };

    test('version 1 file imports every Subscription with no icon', () async {
      final document = _document(
        subscriptions: [
          _subscription(id: _uuid('v1-sub')),
          // รุ่น 1 ไม่มีช่องนี้ ถ้ามีมาก็ไม่อ่าน
          _subscription(id: _uuid('v1-sub-stray'))..['icon'] = 'netflix',
        ],
      );

      final result = await DriftImportRepository(
        db,
        owner,
      ).importJson(jsonEncode(document));

      expect(result.added, 2);
      expect(await iconsById(), {
        _uuid('v1-sub'): null,
        _uuid('v1-sub-stray'): null,
      });
    });

    test(
      'version 2 file keeps known, unknown and missing icons as written',
      () async {
        final document = _document(
          version: 2,
          subscriptions: [
            _subscription(id: _uuid('known'))..['icon'] = 'netflix',
            _subscription(id: _uuid('unknown'))
              ..['icon'] = 'service-from-a-newer-app',
            _subscription(id: _uuid('letter'))..['icon'] = null,
            _subscription(id: _uuid('no-key')),
          ],
        );

        final result = await DriftImportRepository(
          db,
          owner,
        ).importJson(jsonEncode(document));

        expect(result.added, 4);
        expect(await iconsById(), {
          _uuid('known'): 'netflix',
          _uuid('unknown'): 'service-from-a-newer-app',
          _uuid('letter'): null,
          _uuid('no-key'): null,
        });
      },
    );

    test('newer version 2 row replaces the icon of an older row', () async {
      await db
          .into(db.subscriptions)
          .insert(
            SubscriptionsCompanion.insert(
              id: _uuid('existing'),
              userId: const Value('user-a'),
              name: 'Netflix',
              category: SubCategory.entertain,
              billingCycle: BillingCycle.monthly,
              price: 419,
              nextBillingDate: DateTime(2026, 9, 20),
              status: SubscriptionStatus.active,
              icon: const Value('netflix'),
              createdAt: DateTime.utc(2026, 9),
              updatedAt: DateTime.utc(2026, 9),
              syncPending: const Value(false),
            ),
          );
      final document = _document(
        version: 2,
        subscriptions: [
          _subscription(
            id: _uuid('existing'),
            updatedAt: '2026-09-03T00:00:00.000Z',
          )..['icon'] = null,
        ],
      );

      final result = await DriftImportRepository(
        db,
        owner,
      ).importJson(jsonEncode(document));

      expect(result.updated, 1);
      final row = await db.select(db.subscriptions).getSingle();
      expect(row.icon, isNull);
      expect(row.syncPending, isTrue);
    });

    for (final bad in <Object>[42, true, '', <String>[]]) {
      test('version 2 rejects icon ${jsonEncode(bad)}', () async {
        final document = _document(
          version: 2,
          projects: [
            _project(
              id: _uuid('would-have-been-valid'),
              name: 'Valid project',
              updatedAt: '2026-09-02T00:00:00.000Z',
            ),
          ],
          subscriptions: [
            _subscription(id: _uuid('bad-icon'))..['icon'] = bad,
          ],
        );

        await expectLater(
          DriftImportRepository(db, owner).importJson(jsonEncode(document)),
          throwsA(
            isA<FormatException>().having(
              (error) => error.message,
              'message',
              contains('icon'),
            ),
          ),
        );
        expect(await db.select(db.projects).get(), isEmpty);
        expect(await db.select(db.subscriptions).get(), isEmpty);
      });
    }

    test('rejects a version newer than this app writes', () async {
      final document = _document(
        version: exportVersion + 1,
        subscriptions: [_subscription(id: _uuid('from-the-future'))],
      );

      await expectLater(
        DriftImportRepository(db, owner).importJson(jsonEncode(document)),
        throwsA(isA<FormatException>()),
      );
      expect(await db.select(db.subscriptions).get(), isEmpty);
    });
  });
}

String _uuid(String seed) {
  var hash = 0;
  for (final unit in seed.codeUnits) {
    hash = (hash * 31 + unit) & 0xffffffffffff;
  }
  return '00000000-0000-4000-8000-'
      '${hash.toRadixString(16).padLeft(12, '0')}';
}

Map<String, dynamic> _document({
  List<Map<String, dynamic>> projects = const [],
  List<Map<String, dynamic>> tasks = const [],
  List<Map<String, dynamic>> events = const [],
  List<Map<String, dynamic>> subscriptions = const [],
  int version = 1,
}) => {
  'format': 'chronoshifts-export',
  'version': version,
  'exportedAt': '2026-09-10T00:00:00.000Z',
  'projects': projects,
  'tasks': tasks,
  'events': events,
  'subscriptions': subscriptions,
};

Map<String, dynamic> _project({
  required String id,
  required String name,
  required String updatedAt,
}) => {
  'id': id,
  'name': name,
  'color': '#112233',
  'start_date': null,
  'end_date': null,
  'created_at': '2026-09-01T00:00:00.000Z',
  'updated_at': updatedAt,
  'deleted_at': null,
};

Map<String, dynamic> _task({
  required String id,
  required String title,
  required String updatedAt,
  String? projectId,
}) => {
  'id': id,
  'project_id': projectId,
  'title': title,
  'done': false,
  'start_date': null,
  'end_date': null,
  'detail': '',
  'note': '',
  'created_at': '2026-09-01T00:00:00.000Z',
  'updated_at': updatedAt,
  'deleted_at': null,
};

Map<String, dynamic> _event({
  required String id,
  required String updatedAt,
  String? projectId,
}) => {
  'id': id,
  'project_id': projectId,
  'title': 'Event',
  'event_date': '2026-09-05',
  'start_time': '09:00',
  'end_time': '10:00',
  'kind': 'online',
  'meeting_link': '',
  'travel_minutes': 30,
  'created_at': '2026-09-01T00:00:00.000Z',
  'updated_at': updatedAt,
  'deleted_at': null,
};

/// แถวบริการของไฟล์รุ่น 1 — ไม่มีช่อง `icon` เพราะรุ่น 1 ไม่เคยเขียนมัน
Map<String, dynamic> _subscription({
  required String id,
  String name = 'Netflix',
  String updatedAt = '2026-09-02T00:00:00.000Z',
}) => {
  'id': id,
  'name': name,
  'category': 'entertain',
  'billing_cycle': 'monthly',
  'price': 419,
  'currency': 'THB',
  'next_billing_date': '2026-09-20',
  'payment': '',
  'account': '',
  'auto_renew': false,
  'note': '',
  'status': 'active',
  'created_at': '2026-09-01T00:00:00.000Z',
  'updated_at': updatedAt,
  'deleted_at': null,
};
