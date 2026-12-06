import 'dart:convert';

import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/database/owner_scope.dart';
import 'package:chronoshifts/core/domain/day_time.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/export/domain/repositories/export_repository.dart';

class DriftExportRepository implements ExportRepository {
  DriftExportRepository(this._db, this._activeOwner);

  final AppDatabase _db;
  final ActiveOwner _activeOwner;

  @override
  Future<String> exportJson() async {
    final userId = _activeOwner.userId;
    final document = await _db.transaction(() async {
      final projects = await _projects(userId);
      final tasks = await _tasks(userId);
      final events = await _events(userId);
      final subscriptions = await _subscriptions(userId);

      return <String, Object?>{
        'format': exportFormat,
        'version': exportVersion,
        'exportedAt': _timestamp(DateTime.now()),
        'projects': projects.map(_projectJson).toList(growable: false),
        'tasks': tasks.map(_taskJson).toList(growable: false),
        'events': events.map(_eventJson).toList(growable: false),
        'subscriptions': subscriptions
            .map(_subscriptionJson)
            .toList(growable: false),
      };
    });

    return const JsonEncoder.withIndent('  ').convert(document);
  }

  Future<List<ProjectRow>> _projects(String? userId) async {
    final query = _db.select(_db.projects)
      ..where((row) => ownedBy(row.userId, userId));
    final rows = await query.get();
    rows.sort((a, b) => a.id.compareTo(b.id));
    return rows;
  }

  Future<List<TaskRow>> _tasks(String? userId) async {
    final query = _db.select(_db.tasks)
      ..where((row) => ownedBy(row.userId, userId));
    final rows = await query.get();
    rows.sort((a, b) => a.id.compareTo(b.id));
    return rows;
  }

  Future<List<EventRow>> _events(String? userId) async {
    final query = _db.select(_db.events)
      ..where((row) => ownedBy(row.userId, userId));
    final rows = await query.get();
    rows.sort((a, b) => a.id.compareTo(b.id));
    return rows;
  }

  Future<List<SubscriptionRow>> _subscriptions(String? userId) async {
    final query = _db.select(_db.subscriptions)
      ..where((row) => ownedBy(row.userId, userId));
    final rows = await query.get();
    rows.sort((a, b) => a.id.compareTo(b.id));
    return rows;
  }

  Map<String, Object?> _projectJson(ProjectRow row) => {
    'id': row.id,
    'name': row.name,
    'color': row.color,
    'start_date': _date(row.startDate),
    'end_date': _date(row.endDate),
    'created_at': _timestamp(row.createdAt),
    'updated_at': _timestamp(row.updatedAt),
    'deleted_at': _nullableTimestamp(row.deletedAt),
  };

  Map<String, Object?> _taskJson(TaskRow row) => {
    'id': row.id,
    'project_id': row.projectId,
    'title': row.title,
    'done': row.done,
    'start_date': _date(row.startDate),
    'end_date': _date(row.endDate),
    'detail': row.detail,
    'note': row.note,
    'created_at': _timestamp(row.createdAt),
    'updated_at': _timestamp(row.updatedAt),
    'deleted_at': _nullableTimestamp(row.deletedAt),
  };

  Map<String, Object?> _eventJson(EventRow row) => {
    'id': row.id,
    'project_id': row.projectId,
    'title': row.title,
    'event_date': _date(row.eventDate),
    'start_time': formatDayTime(row.startTime),
    'end_time': formatDayTime(row.endTime),
    'kind': row.kind.name,
    'meeting_link': row.meetingLink,
    'travel_minutes': row.travelMinutes,
    'reminder_minutes': row.reminderMinutes,
    'alarm': row.alarm,
    'created_at': _timestamp(row.createdAt),
    'updated_at': _timestamp(row.updatedAt),
    'deleted_at': _nullableTimestamp(row.deletedAt),
  };

  Map<String, Object?> _subscriptionJson(SubscriptionRow row) => {
    'id': row.id,
    'name': row.name,
    'category': row.category.name,
    'billing_cycle': row.billingCycle.name,
    'price': row.price,
    'currency': row.currency,
    'next_billing_date': _date(row.nextBillingDate),
    'payment': row.payment,
    'account': row.account,
    'auto_renew': row.autoRenew,
    'note': row.note,
    'status': row.status.name,
    'icon': row.icon,
    'reminder_days': row.reminderDays,
    'last_billed_date': _date(row.lastBilledDate),
    'created_at': _timestamp(row.createdAt),
    'updated_at': _timestamp(row.updatedAt),
    'deleted_at': _nullableTimestamp(row.deletedAt),
  };

  String? _date(DateTime? value) {
    if (value == null) return null;
    return '${value.year.toString().padLeft(4, '0')}-'
        '${value.month.toString().padLeft(2, '0')}-'
        '${value.day.toString().padLeft(2, '0')}';
  }

  String _timestamp(DateTime value) => value.toUtc().toIso8601String();

  String? _nullableTimestamp(DateTime? value) =>
      value == null ? null : _timestamp(value);
}
