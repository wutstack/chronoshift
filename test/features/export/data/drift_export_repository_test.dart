import 'dart:convert';

import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/export/data/drift_export_repository.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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

  test(
    'exports the complete active User dataset without owner or sync fields',
    () async {
      final created = DateTime.utc(2026, 9, 1, 2, 3);
      final updated = DateTime.utc(2026, 9, 2, 3, 4);
      final deleted = DateTime.utc(2026, 9, 3, 4, 5);

      await db
          .into(db.projects)
          .insert(
            ProjectsCompanion.insert(
              id: 'project-a',
              userId: const Value('user-a'),
              name: 'Project A',
              color: '#112233',
              startDate: Value(DateTime(2026, 9)),
              endDate: Value(DateTime(2026, 9, 30)),
              createdAt: created,
              updatedAt: updated,
              syncPending: const Value(false),
            ),
          );
      await db
          .into(db.tasks)
          .insert(
            TasksCompanion.insert(
              id: 'task-a',
              userId: const Value('user-a'),
              projectId: const Value('project-a'),
              title: 'Task A',
              done: const Value(true),
              startDate: Value(DateTime(2026, 9, 2)),
              endDate: Value(DateTime(2026, 9, 4)),
              detail: const Value('detail'),
              note: const Value('note'),
              createdAt: created,
              updatedAt: updated,
              deletedAt: Value(deleted),
              syncPending: const Value(true),
            ),
          );
      await db
          .into(db.events)
          .insert(
            EventsCompanion.insert(
              id: 'event-a',
              userId: const Value('user-a'),
              projectId: const Value('project-a'),
              title: 'Event A',
              eventDate: DateTime(2026, 9, 5),
              startTime: const Duration(hours: 9, minutes: 15),
              endTime: const Duration(hours: 10, minutes: 45),
              kind: EventKind.online,
              meetingLink: const Value('https://meet.example.com/a'),
              travelMinutes: const Value(15),
              reminderMinutes: const Value(45),
              alarm: const Value(true),
              createdAt: created,
              updatedAt: updated,
              syncPending: const Value(false),
            ),
          );
      await db
          .into(db.subscriptions)
          .insert(
            SubscriptionsCompanion.insert(
              id: 'sub-a',
              userId: const Value('user-a'),
              name: 'Sub A',
              category: SubCategory.work,
              billingCycle: BillingCycle.monthly,
              price: 199.5,
              currency: const Value('THB'),
              nextBillingDate: DateTime(2026, 10),
              payment: const Value('card'),
              account: const Value('work@example.com'),
              autoRenew: const Value(false),
              note: const Value('sub note'),
              status: SubscriptionStatus.active,
              icon: const Value('notion'),
              reminderDays: const Value(7),
              lastBilledDate: Value(DateTime(2026, 9, 3)),
              createdAt: created,
              updatedAt: updated,
              syncPending: const Value(true),
            ),
          );

      await db
          .into(db.projects)
          .insert(
            ProjectsCompanion.insert(
              id: 'project-b',
              userId: const Value('user-b'),
              name: 'Project B',
              color: 'blue',
              createdAt: created,
              updatedAt: updated,
            ),
          );
      await db
          .into(db.tasks)
          .insert(
            TasksCompanion.insert(
              id: 'task-b',
              userId: const Value('user-b'),
              title: 'Task B',
              createdAt: created,
              updatedAt: updated,
            ),
          );
      await db
          .into(db.events)
          .insert(
            EventsCompanion.insert(
              id: 'event-b',
              userId: const Value('user-b'),
              title: 'Event B',
              eventDate: DateTime(2026, 9, 6),
              startTime: const Duration(hours: 11),
              endTime: const Duration(hours: 12),
              kind: EventKind.onsite,
              createdAt: created,
              updatedAt: updated,
            ),
          );
      await db
          .into(db.subscriptions)
          .insert(
            SubscriptionsCompanion.insert(
              id: 'sub-b',
              userId: const Value('user-b'),
              name: 'Sub B',
              category: SubCategory.other,
              billingCycle: BillingCycle.yearly,
              price: 999,
              nextBillingDate: DateTime(2027),
              status: SubscriptionStatus.cancelled,
              createdAt: created,
              updatedAt: updated,
            ),
          );
      await db
          .into(db.projects)
          .insert(
            ProjectsCompanion.insert(
              id: 'project-guest',
              userId: const Value(null),
              name: 'Guest project',
              color: 'green',
              createdAt: created,
              updatedAt: updated,
            ),
          );
      await db
          .into(db.tasks)
          .insert(
            TasksCompanion.insert(
              id: 'task-guest',
              userId: const Value(null),
              title: 'Guest task',
              createdAt: created,
              updatedAt: updated,
            ),
          );
      await db
          .into(db.events)
          .insert(
            EventsCompanion.insert(
              id: 'event-guest',
              userId: const Value(null),
              title: 'Guest event',
              eventDate: DateTime(2026, 9, 7),
              startTime: const Duration(hours: 13),
              endTime: const Duration(hours: 14),
              kind: EventKind.online,
              createdAt: created,
              updatedAt: updated,
            ),
          );
      await db
          .into(db.subscriptions)
          .insert(
            SubscriptionsCompanion.insert(
              id: 'sub-guest',
              userId: const Value(null),
              name: 'Guest sub',
              category: SubCategory.other,
              billingCycle: BillingCycle.monthly,
              price: 49,
              nextBillingDate: DateTime(2026, 11),
              status: SubscriptionStatus.active,
              createdAt: created,
              updatedAt: updated,
            ),
          );

      final repository = DriftExportRepository(db, owner);
      final beforeExport = DateTime.now().toUtc();
      final document =
          jsonDecode(await repository.exportJson()) as Map<String, dynamic>;
      final afterExport = DateTime.now().toUtc();

      expect(document['format'], 'chronoshifts-export');
      expect(document['version'], 3);
      final exportedAt = DateTime.parse(document['exportedAt']! as String);
      expect(exportedAt.isBefore(beforeExport), isFalse);
      expect(exportedAt.isAfter(afterExport), isFalse);

      final projects = document['projects']! as List<dynamic>;
      final tasks = document['tasks']! as List<dynamic>;
      final events = document['events']! as List<dynamic>;
      final subscriptions = document['subscriptions']! as List<dynamic>;

      expect(projects, hasLength(1));
      expect(tasks, hasLength(1));
      expect(events, hasLength(1));
      expect(subscriptions, hasLength(1));

      expect(projects.single, {
        'id': 'project-a',
        'name': 'Project A',
        'color': '#112233',
        'start_date': '2026-09-01',
        'end_date': '2026-09-30',
        'created_at': created.toIso8601String(),
        'updated_at': updated.toIso8601String(),
        'deleted_at': null,
      });
      expect(tasks.single, {
        'id': 'task-a',
        'project_id': 'project-a',
        'title': 'Task A',
        'done': true,
        'start_date': '2026-09-02',
        'end_date': '2026-09-04',
        'detail': 'detail',
        'note': 'note',
        'created_at': created.toIso8601String(),
        'updated_at': updated.toIso8601String(),
        'deleted_at': deleted.toIso8601String(),
      });
      expect(events.single, {
        'id': 'event-a',
        'project_id': 'project-a',
        'title': 'Event A',
        'event_date': '2026-09-05',
        'start_time': '09:15',
        'end_time': '10:45',
        'kind': 'online',
        'meeting_link': 'https://meet.example.com/a',
        'travel_minutes': 15,
        'reminder_minutes': 45,
        'alarm': true,
        'created_at': created.toIso8601String(),
        'updated_at': updated.toIso8601String(),
        'deleted_at': null,
      });
      expect(subscriptions.single, {
        'id': 'sub-a',
        'name': 'Sub A',
        'category': 'work',
        'billing_cycle': 'monthly',
        'price': 199.5,
        'currency': 'THB',
        'next_billing_date': '2026-10-01',
        'payment': 'card',
        'account': 'work@example.com',
        'auto_renew': false,
        'note': 'sub note',
        'status': 'active',
        'icon': 'notion',
        'reminder_days': 7,
        'last_billed_date': '2026-09-03',
        'created_at': created.toIso8601String(),
        'updated_at': updated.toIso8601String(),
        'deleted_at': null,
      });

      for (final rows in [projects, tasks, events, subscriptions]) {
        for (final row in rows.cast<Map<String, dynamic>>()) {
          expect(row, isNot(contains('user_id')));
          expect(row, isNot(contains('sync_pending')));
          expect(row, isNot(contains('server_updated_at')));
        }
      }
    },
  );

  test(
    'Guest export contains only Guest rows across every application table',
    () async {
      final stamp = DateTime.utc(2026, 9);
      await db
          .into(db.projects)
          .insert(
            ProjectsCompanion.insert(
              id: 'project-user-a',
              userId: const Value('user-a'),
              name: 'User A project',
              color: 'green',
              createdAt: stamp,
              updatedAt: stamp,
            ),
          );
      await db
          .into(db.tasks)
          .insert(
            TasksCompanion.insert(
              id: 'task-user-a',
              userId: const Value('user-a'),
              title: 'User A task',
              createdAt: stamp,
              updatedAt: stamp,
            ),
          );
      await db
          .into(db.events)
          .insert(
            EventsCompanion.insert(
              id: 'event-user-a',
              userId: const Value('user-a'),
              title: 'User A event',
              eventDate: DateTime(2026, 9, 2),
              startTime: const Duration(hours: 9),
              endTime: const Duration(hours: 10),
              kind: EventKind.online,
              createdAt: stamp,
              updatedAt: stamp,
            ),
          );
      await db
          .into(db.subscriptions)
          .insert(
            SubscriptionsCompanion.insert(
              id: 'sub-user-a',
              userId: const Value('user-a'),
              name: 'User A sub',
              category: SubCategory.other,
              billingCycle: BillingCycle.monthly,
              price: 99,
              nextBillingDate: DateTime(2026, 10),
              status: SubscriptionStatus.active,
              createdAt: stamp,
              updatedAt: stamp,
            ),
          );

      await db
          .into(db.projects)
          .insert(
            ProjectsCompanion.insert(
              id: 'project-guest',
              userId: const Value(null),
              name: 'Guest project',
              color: 'blue',
              createdAt: stamp,
              updatedAt: stamp,
            ),
          );
      await db
          .into(db.tasks)
          .insert(
            TasksCompanion.insert(
              id: 'task-guest',
              userId: const Value(null),
              title: 'Guest task',
              createdAt: stamp,
              updatedAt: stamp,
            ),
          );
      await db
          .into(db.events)
          .insert(
            EventsCompanion.insert(
              id: 'event-guest',
              userId: const Value(null),
              title: 'Guest event',
              eventDate: DateTime(2026, 9, 3),
              startTime: const Duration(hours: 11),
              endTime: const Duration(hours: 12),
              kind: EventKind.onsite,
              createdAt: stamp,
              updatedAt: stamp,
            ),
          );
      await db
          .into(db.subscriptions)
          .insert(
            SubscriptionsCompanion.insert(
              id: 'sub-guest',
              userId: const Value(null),
              name: 'Guest sub',
              category: SubCategory.other,
              billingCycle: BillingCycle.yearly,
              price: 499,
              nextBillingDate: DateTime(2027),
              status: SubscriptionStatus.cancelled,
              createdAt: stamp,
              updatedAt: stamp,
            ),
          );

      owner.setUserId(null);
      final repository = DriftExportRepository(db, owner);
      final document =
          jsonDecode(await repository.exportJson()) as Map<String, dynamic>;

      String onlyId(String key) {
        final rows = document[key]! as List<dynamic>;
        expect(rows, hasLength(1));
        return (rows.single as Map<String, dynamic>)['id']! as String;
      }

      expect(onlyId('projects'), 'project-guest');
      expect(onlyId('tasks'), 'task-guest');
      expect(onlyId('events'), 'event-guest');
      expect(onlyId('subscriptions'), 'sub-guest');
    },
  );

  test('a Subscription without a Service icon exports icon as null', () async {
    final stamp = DateTime.utc(2026, 12, 6);
    await db
        .into(db.subscriptions)
        .insert(
          SubscriptionsCompanion.insert(
            id: 'sub-letter',
            userId: const Value('user-a'),
            name: 'ค่าฟิตเนส',
            category: SubCategory.fitness,
            billingCycle: BillingCycle.monthly,
            price: 990,
            nextBillingDate: DateTime(2026, 12, 20),
            status: SubscriptionStatus.active,
            createdAt: stamp,
            updatedAt: stamp,
          ),
        );

    final document =
        jsonDecode(await DriftExportRepository(db, owner).exportJson())
            as Map<String, dynamic>;
    final row =
        (document['subscriptions']! as List<dynamic>).single
            as Map<String, dynamic>;

    expect(row, containsPair('icon', null));
  });

  test('ไม่เตือนและไม่รู้วันตัดเงินล่าสุด ส่งออกเป็น null', () async {
    final stamp = DateTime.utc(2026, 12, 6);
    await db
        .into(db.events)
        .insert(
          EventsCompanion.insert(
            id: 'event-quiet',
            userId: const Value('user-a'),
            title: 'ไม่เตือน',
            eventDate: DateTime(2026, 12, 7),
            startTime: const Duration(hours: 9),
            endTime: const Duration(hours: 10),
            kind: EventKind.online,
            reminderMinutes: const Value(null),
            createdAt: stamp,
            updatedAt: stamp,
          ),
        );
    await db
        .into(db.subscriptions)
        .insert(
          SubscriptionsCompanion.insert(
            id: 'sub-quiet',
            userId: const Value('user-a'),
            name: 'ไม่เตือน',
            category: SubCategory.other,
            billingCycle: BillingCycle.monthly,
            price: 10,
            nextBillingDate: DateTime(2026, 12, 20),
            status: SubscriptionStatus.active,
            reminderDays: const Value(null),
            createdAt: stamp,
            updatedAt: stamp,
          ),
        );

    final document =
        jsonDecode(await DriftExportRepository(db, owner).exportJson())
            as Map<String, dynamic>;
    final event =
        (document['events']! as List<dynamic>).single as Map<String, dynamic>;
    final subscription =
        (document['subscriptions']! as List<dynamic>).single
            as Map<String, dynamic>;

    expect(event, containsPair('reminder_minutes', null));
    expect(event, containsPair('alarm', false));
    expect(subscription, containsPair('reminder_days', null));
    expect(subscription, containsPair('last_billed_date', null));
  });
}
