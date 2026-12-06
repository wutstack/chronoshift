import 'dart:convert';

import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/domain/date_range.dart';
import 'package:chronoshifts/core/domain/day_time.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/export/domain/repositories/export_repository.dart';
import 'package:chronoshifts/features/import/domain/repositories/import_repository.dart';
import 'package:chronoshifts/features/sub/domain/billing_reminder_rules.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/subscription_price.dart';
import 'package:chronoshifts/features/sync/domain/sync_write_notifier.dart';
import 'package:chronoshifts/features/time/domain/conflict.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/domain/event_reminder_rules.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

class DriftImportRepository implements ImportRepository {
  DriftImportRepository(
    this._db,
    this._activeOwner, {
    this.syncWrites,
  });

  final AppDatabase _db;
  final ActiveOwner _activeOwner;
  final SyncWriteNotifier? syncWrites;

  @override
  Future<ImportResult> importJson(String json) async {
    final document = _ImportDocument.parse(json);
    final userId = _activeOwner.userId;
    var added = 0;
    var updated = 0;
    var skipped = 0;

    void record(_MergeOutcome outcome) {
      switch (outcome) {
        case _MergeOutcome.added:
          added++;
        case _MergeOutcome.updated:
          updated++;
        case _MergeOutcome.skipped:
          skipped++;
      }
    }

    await _db.transaction(() async {
      for (final row in document.projects) {
        record(await _mergeProject(row, userId));
      }
      for (final row in document.tasks) {
        record(await _mergeTask(row, userId));
      }
      for (final row in document.events) {
        record(await _mergeEvent(row, userId));
      }
      for (final row in document.subscriptions) {
        record(await _mergeSubscription(row, userId));
      }
    });

    if (added + updated > 0) {
      syncWrites?.notify(userId);
    }
    return ImportResult(added: added, updated: updated, skipped: skipped);
  }

  Future<_MergeOutcome> _mergeProject(
    _ImportProject row,
    String? userId,
  ) async {
    final local = await (_db.select(
      _db.projects,
    )..where((r) => r.id.equals(row.id))).getSingleOrNull();
    if (local != null) {
      if (local.userId != userId || !row.updatedAt.isAfter(local.updatedAt)) {
        return _MergeOutcome.skipped;
      }
    }

    await _db
        .into(_db.projects)
        .insertOnConflictUpdate(
          ProjectsCompanion.insert(
            id: row.id,
            userId: Value(userId),
            name: row.name,
            color: row.color,
            startDate: Value(row.startDate),
            endDate: Value(row.endDate),
            createdAt: row.createdAt,
            updatedAt: row.updatedAt,
            deletedAt: Value(row.deletedAt),
            syncPending: const Value(true),
          ),
        );
    return local == null ? _MergeOutcome.added : _MergeOutcome.updated;
  }

  Future<_MergeOutcome> _mergeTask(_ImportTask row, String? userId) async {
    final local = await (_db.select(
      _db.tasks,
    )..where((r) => r.id.equals(row.id))).getSingleOrNull();
    if (local != null) {
      if (local.userId != userId || !row.updatedAt.isAfter(local.updatedAt)) {
        return _MergeOutcome.skipped;
      }
    }

    final projectId = await _ownedProjectId(row.projectId, userId);
    await _db
        .into(_db.tasks)
        .insertOnConflictUpdate(
          TasksCompanion.insert(
            id: row.id,
            userId: Value(userId),
            projectId: Value(projectId),
            title: row.title,
            done: Value(row.done),
            startDate: Value(row.startDate),
            endDate: Value(row.endDate),
            detail: Value(row.detail),
            note: Value(row.note),
            createdAt: row.createdAt,
            updatedAt: row.updatedAt,
            deletedAt: Value(row.deletedAt),
            syncPending: const Value(true),
          ),
        );
    return local == null ? _MergeOutcome.added : _MergeOutcome.updated;
  }

  Future<_MergeOutcome> _mergeEvent(_ImportEvent row, String? userId) async {
    final local = await (_db.select(
      _db.events,
    )..where((r) => r.id.equals(row.id))).getSingleOrNull();
    if (local != null) {
      if (local.userId != userId || !row.updatedAt.isAfter(local.updatedAt)) {
        return _MergeOutcome.skipped;
      }
    }

    final projectId = await _ownedProjectId(row.projectId, userId);
    await _db
        .into(_db.events)
        .insertOnConflictUpdate(
          EventsCompanion.insert(
            id: row.id,
            userId: Value(userId),
            projectId: Value(projectId),
            title: row.title,
            eventDate: row.eventDate,
            startTime: row.startTime,
            endTime: row.endTime,
            kind: row.kind,
            meetingLink: Value(row.meetingLink),
            travelMinutes: Value(row.travelMinutes),
            reminderMinutes: Value(row.reminderMinutes),
            alarm: Value(row.alarm),
            createdAt: row.createdAt,
            updatedAt: row.updatedAt,
            deletedAt: Value(row.deletedAt),
            syncPending: const Value(true),
          ),
        );
    return local == null ? _MergeOutcome.added : _MergeOutcome.updated;
  }

  Future<_MergeOutcome> _mergeSubscription(
    _ImportSubscription row,
    String? userId,
  ) async {
    final local = await (_db.select(
      _db.subscriptions,
    )..where((r) => r.id.equals(row.id))).getSingleOrNull();
    if (local != null) {
      if (local.userId != userId || !row.updatedAt.isAfter(local.updatedAt)) {
        return _MergeOutcome.skipped;
      }
    }

    await _db
        .into(_db.subscriptions)
        .insertOnConflictUpdate(
          SubscriptionsCompanion.insert(
            id: row.id,
            userId: Value(userId),
            name: row.name,
            category: row.category,
            billingCycle: row.billingCycle,
            price: row.price,
            currency: Value(row.currency),
            nextBillingDate: row.nextBillingDate,
            payment: Value(row.payment),
            account: Value(row.account),
            autoRenew: Value(row.autoRenew),
            note: Value(row.note),
            status: row.status,
            icon: Value(row.icon),
            reminderDays: Value(row.reminderDays),
            lastBilledDate: Value(row.lastBilledDate),
            createdAt: row.createdAt,
            updatedAt: row.updatedAt,
            deletedAt: Value(row.deletedAt),
            syncPending: const Value(true),
          ),
        );
    return local == null ? _MergeOutcome.added : _MergeOutcome.updated;
  }

  Future<String?> _ownedProjectId(String? projectId, String? userId) async {
    if (projectId == null) return null;
    final project = await (_db.select(
      _db.projects,
    )..where((r) => r.id.equals(projectId))).getSingleOrNull();
    if (project == null || project.userId != userId) return null;
    return projectId;
  }
}

enum _MergeOutcome { added, updated, skipped }

class _ImportDocument {
  const _ImportDocument({
    required this.projects,
    required this.tasks,
    required this.events,
    required this.subscriptions,
  });

  factory _ImportDocument.parse(String source) {
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException {
      throw const FormatException('ไฟล์ JSON ไม่ถูกต้อง');
    }
    final root = _asMap(decoded, 'root');
    if (_string(root, 'format') != exportFormat) {
      throw const FormatException('รูปแบบไฟล์ไม่รองรับ');
    }
    final version = _integer(root, 'version');
    if (!importableExportVersions.contains(version)) {
      throw const FormatException('เวอร์ชันไฟล์ไม่รองรับ');
    }
    _timestamp(root, 'exportedAt');

    final projects = _list(root, 'projects')
        .map((row) => _ImportProject.parse(_asMap(row, 'projects')))
        .toList(growable: false);
    final tasks = _list(root, 'tasks')
        .map((row) => _ImportTask.parse(_asMap(row, 'tasks')))
        .toList(growable: false);
    final events = _list(root, 'events')
        .map(
          (row) => _ImportEvent.parse(_asMap(row, 'events'), version: version),
        )
        .toList(growable: false);
    final subscriptions = _list(root, 'subscriptions')
        .map(
          (row) => _ImportSubscription.parse(
            _asMap(row, 'subscriptions'),
            version: version,
          ),
        )
        .toList(growable: false);

    _requireUniqueIds('projects', projects.map((row) => row.id));
    _requireUniqueIds('tasks', tasks.map((row) => row.id));
    _requireUniqueIds('events', events.map((row) => row.id));
    _requireUniqueIds('subscriptions', subscriptions.map((row) => row.id));

    return _ImportDocument(
      projects: projects,
      tasks: tasks,
      events: events,
      subscriptions: subscriptions,
    );
  }

  final List<_ImportProject> projects;
  final List<_ImportTask> tasks;
  final List<_ImportEvent> events;
  final List<_ImportSubscription> subscriptions;
}

class _ImportProject {
  const _ImportProject({
    required this.id,
    required this.name,
    required this.color,
    required this.startDate,
    required this.endDate,
    required this.createdAt,
    required this.updatedAt,
    required this.deletedAt,
  });

  factory _ImportProject.parse(Map<String, dynamic> row) {
    final startDate = _nullableDate(row, 'start_date');
    final endDate = _nullableDate(row, 'end_date');
    _requireValidDateRange(startDate, endDate, 'projects');

    return _ImportProject(
      id: _uuidV4(row, 'id'),
      name: _boundedString(row, 'name', min: 1, max: 120),
      color: _string(row, 'color'),
      startDate: startDate,
      endDate: endDate,
      createdAt: _timestamp(row, 'created_at'),
      updatedAt: _timestamp(row, 'updated_at'),
      deletedAt: _nullableTimestamp(row, 'deleted_at'),
    );
  }

  final String id;
  final String name;
  final String color;
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
}

class _ImportTask {
  const _ImportTask({
    required this.id,
    required this.projectId,
    required this.title,
    required this.done,
    required this.startDate,
    required this.endDate,
    required this.detail,
    required this.note,
    required this.createdAt,
    required this.updatedAt,
    required this.deletedAt,
  });

  factory _ImportTask.parse(Map<String, dynamic> row) {
    final startDate = _nullableDate(row, 'start_date');
    final endDate = _nullableDate(row, 'end_date');
    _requireValidDateRange(startDate, endDate, 'tasks');

    return _ImportTask(
      id: _uuidV4(row, 'id'),
      projectId: _nullableUuidV4(row, 'project_id'),
      title: _boundedString(row, 'title', min: 1, max: 200),
      done: _boolean(row, 'done'),
      startDate: startDate,
      endDate: endDate,
      detail: _string(row, 'detail'),
      note: _string(row, 'note'),
      createdAt: _timestamp(row, 'created_at'),
      updatedAt: _timestamp(row, 'updated_at'),
      deletedAt: _nullableTimestamp(row, 'deleted_at'),
    );
  }

  final String id;
  final String? projectId;
  final String title;
  final bool done;
  final DateTime? startDate;
  final DateTime? endDate;
  final String detail;
  final String note;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
}

class _ImportEvent {
  const _ImportEvent({
    required this.id,
    required this.projectId,
    required this.title,
    required this.eventDate,
    required this.startTime,
    required this.endTime,
    required this.kind,
    required this.meetingLink,
    required this.travelMinutes,
    required this.reminderMinutes,
    required this.alarm,
    required this.createdAt,
    required this.updatedAt,
    required this.deletedAt,
  });

  factory _ImportEvent.parse(
    Map<String, dynamic> row, {
    required int version,
  }) {
    final start = _dayTime(row, 'start_time');
    final end = _dayTime(row, 'end_time');
    final travelMinutes = _integer(row, 'travel_minutes');
    _requireValidTimeRange(start, end);
    _requireValidTravelMinutes(travelMinutes);

    // รุ่น 1/2 ไม่มีช่องเตือน ได้ค่าตั้งต้นชุดเดียวกับ migration v9 และไม่อ่าน
    // ช่องเหล่านี้เลยแม้มี เพราะรุ่นนั้นไม่เคยเขียนมันออกมา
    final reminderMinutes = version < 3
        ? defaultEventReminderMinutes
        : _nullableInteger(row, 'reminder_minutes');
    _requireValidReminderMinutes(reminderMinutes);

    return _ImportEvent(
      id: _uuidV4(row, 'id'),
      projectId: _nullableUuidV4(row, 'project_id'),
      title: _boundedString(row, 'title', min: 1, max: 200),
      eventDate: _date(row, 'event_date'),
      startTime: start,
      endTime: end,
      kind: _enumValue(EventKind.values, _string(row, 'kind'), 'kind'),
      meetingLink: _string(row, 'meeting_link'),
      travelMinutes: travelMinutes,
      reminderMinutes: reminderMinutes,
      alarm: version >= 3 && _boolean(row, 'alarm'),
      createdAt: _timestamp(row, 'created_at'),
      updatedAt: _timestamp(row, 'updated_at'),
      deletedAt: _nullableTimestamp(row, 'deleted_at'),
    );
  }

  final String id;
  final String? projectId;
  final String title;
  final DateTime eventDate;
  final Duration startTime;
  final Duration endTime;
  final EventKind kind;
  final String meetingLink;
  final int travelMinutes;
  final int? reminderMinutes;
  final bool alarm;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
}

class _ImportSubscription {
  const _ImportSubscription({
    required this.id,
    required this.name,
    required this.category,
    required this.billingCycle,
    required this.price,
    required this.currency,
    required this.nextBillingDate,
    required this.payment,
    required this.account,
    required this.autoRenew,
    required this.note,
    required this.status,
    required this.icon,
    required this.reminderDays,
    required this.lastBilledDate,
    required this.createdAt,
    required this.updatedAt,
    required this.deletedAt,
  });

  factory _ImportSubscription.parse(
    Map<String, dynamic> row, {
    required int version,
  }) {
    final price = _number(row, 'price');
    if (!price.isFinite) {
      throw const FormatException('ราคาบริการต้องเป็นตัวเลขที่ใช้ได้');
    }
    _requireValidPrice(price);

    // รุ่น 1/2 ไม่มีช่องเตือนและวันตัดเงินล่าสุด ได้ค่าตั้งต้นชุดเดียวกับ
    // migration v9 (เตือน 1 วัน, ไม่รู้วันตัดเงินล่าสุด)
    final reminderDays = version < 3
        ? defaultBillingReminderDays
        : _nullableInteger(row, 'reminder_days');
    _requireValidReminderDays(reminderDays);

    return _ImportSubscription(
      id: _uuidV4(row, 'id'),
      name: _boundedString(row, 'name', min: 1, max: 200),
      category: _enumValue(
        SubCategory.values,
        _string(row, 'category'),
        'category',
      ),
      billingCycle: _enumValue(
        BillingCycle.values,
        _string(row, 'billing_cycle'),
        'billing_cycle',
      ),
      price: price,
      currency: _string(row, 'currency'),
      nextBillingDate: _date(row, 'next_billing_date'),
      payment: _string(row, 'payment'),
      account: _string(row, 'account'),
      autoRenew: _boolean(row, 'auto_renew'),
      note: _string(row, 'note'),
      status: _enumValue(
        SubscriptionStatus.values,
        _string(row, 'status'),
        'status',
      ),
      // รุ่น 1 ไม่มีไอคอน ทุกบริการเป็นตัวอักษรตัวแรก ไม่อ่านช่องนี้เลยแม้มี
      // เพราะรุ่น 1 ไม่เคยเขียนมันออกมา
      //
      // key ที่แอปไม่รู้จักรับไว้ตามเดิม ไม่ปฏิเสธทั้งไฟล์ — ไฟล์จากแอปรุ่น
      // ใหม่กว่าที่มีบริการเพิ่มยังนำเข้าได้ จอแสดงเป็นตัวอักษรแทน
      icon: version < 2 ? null : _nullableNonEmptyString(row, 'icon'),
      reminderDays: reminderDays,
      lastBilledDate: version < 3
          ? null
          : _nullableDate(row, 'last_billed_date'),
      createdAt: _timestamp(row, 'created_at'),
      updatedAt: _timestamp(row, 'updated_at'),
      deletedAt: _nullableTimestamp(row, 'deleted_at'),
    );
  }

  final String id;
  final String name;
  final SubCategory category;
  final BillingCycle billingCycle;
  final double price;
  final String currency;
  final DateTime nextBillingDate;
  final String payment;
  final String account;
  final bool autoRenew;
  final String note;
  final SubscriptionStatus status;
  final String? icon;
  final int? reminderDays;
  final DateTime? lastBilledDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
}

void _requireUniqueIds(String table, Iterable<String> ids) {
  final seen = <String>{};
  for (final id in ids) {
    if (!seen.add(id)) {
      throw FormatException('$table มี id ซ้ำ: $id');
    }
  }
}

void _requireValidDateRange(
  DateTime? start,
  DateTime? end,
  String table,
) {
  try {
    assertValidDateRange(start, end);
  } on InvalidDateRangeException {
    throw FormatException('$table มีช่วงวันที่ไม่ถูกต้อง');
  }
}

void _requireValidTimeRange(Duration start, Duration end) {
  try {
    assertValidTimeRange(start, end);
  } on InvalidTimeRangeException {
    throw const FormatException('เวลาจบของนัดหมายต้องไม่ก่อนเวลาเริ่ม');
  }
}

void _requireValidTravelMinutes(int minutes) {
  try {
    assertValidTravelMinutes(minutes);
  } on InvalidTravelMinutesException {
    throw const FormatException('เวลาเดินทางต้องไม่ติดลบ');
  }
}

void _requireValidReminderMinutes(int? minutes) {
  try {
    assertValidReminderMinutes(minutes);
  } on InvalidReminderMinutesException {
    throw const FormatException(
      'นาทีที่เตือนก่อนนัดต้องอยู่ระหว่าง $minEventReminderMinutes–'
      '$maxEventReminderMinutes',
    );
  }
}

void _requireValidReminderDays(int? days) {
  try {
    assertValidReminderDays(days);
  } on InvalidReminderDaysException {
    throw const FormatException(
      'จำนวนวันที่เตือนก่อนตัดเงินต้องอยู่ระหว่าง 0–$maxBillingReminderDays',
    );
  }
}

void _requireValidPrice(double price) {
  try {
    assertValidPrice(price);
  } on InvalidPriceException {
    throw const FormatException('ราคาบริการต้องไม่ติดลบ');
  }
}

Map<String, dynamic> _asMap(Object? value, String field) {
  if (value is! Map<String, dynamic>) {
    throw FormatException('$field ต้องเป็น object');
  }
  return value;
}

List<dynamic> _list(Map<String, dynamic> row, String field) {
  final value = row[field];
  if (value is! List<dynamic>) {
    throw FormatException('$field ต้องเป็นรายการ');
  }
  return value;
}

String _string(Map<String, dynamic> row, String field) {
  final value = row[field];
  if (value is! String) throw FormatException('$field ต้องเป็นข้อความ');
  return value;
}

String _uuidV4(Map<String, dynamic> row, String field) {
  final value = _nonEmptyString(row, field);
  if (!Uuid.isValidUUID(fromString: value) ||
      value.length < 15 ||
      value[14].toLowerCase() != '4') {
    throw FormatException('$field ต้องเป็น UUID v4');
  }
  return value;
}

String? _nullableUuidV4(Map<String, dynamic> row, String field) {
  if (row[field] == null) return null;
  return _uuidV4(row, field);
}

String _nonEmptyString(Map<String, dynamic> row, String field) {
  final value = _string(row, field);
  if (value.isEmpty) throw FormatException('$field ต้องไม่ว่าง');
  return value;
}

String? _nullableNonEmptyString(Map<String, dynamic> row, String field) {
  if (row[field] == null) return null;
  return _nonEmptyString(row, field);
}

String _boundedString(
  Map<String, dynamic> row,
  String field, {
  required int min,
  required int max,
}) {
  final value = _string(row, field);
  if (value.length < min || value.length > max) {
    throw FormatException('$field มีความยาวไม่ถูกต้อง');
  }
  return value;
}

bool _boolean(Map<String, dynamic> row, String field) {
  final value = row[field];
  if (value is! bool) throw FormatException('$field ต้องเป็น boolean');
  return value;
}

int _integer(Map<String, dynamic> row, String field) {
  final value = row[field];
  if (value is! int) throw FormatException('$field ต้องเป็นจำนวนเต็ม');
  return value;
}

int? _nullableInteger(Map<String, dynamic> row, String field) {
  if (row[field] == null) return null;
  return _integer(row, field);
}

double _number(Map<String, dynamic> row, String field) {
  final value = row[field];
  if (value is! num) throw FormatException('$field ต้องเป็นตัวเลข');
  return value.toDouble();
}

DateTime _timestamp(Map<String, dynamic> row, String field) {
  final value = _string(row, field);
  final hasExplicitZone = RegExp(
    r'(?:[zZ]|[+-]\d{2}:\d{2})$',
  ).hasMatch(value);
  final parsed = hasExplicitZone ? DateTime.tryParse(value) : null;
  if (parsed == null || !parsed.isUtc) {
    throw FormatException('$field ต้องเป็น timestamp ที่ระบุ timezone');
  }
  return parsed;
}

DateTime? _nullableTimestamp(Map<String, dynamic> row, String field) {
  if (row[field] == null) return null;
  return _timestamp(row, field);
}

DateTime _date(Map<String, dynamic> row, String field) {
  final value = _string(row, field);
  final match = RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value);
  final parsed = match ? DateTime.tryParse(value) : null;
  if (parsed == null || _formatDate(parsed) != value) {
    throw FormatException('$field ไม่ใช่วันที่ YYYY-MM-DD');
  }
  return parsed;
}

DateTime? _nullableDate(Map<String, dynamic> row, String field) {
  if (row[field] == null) return null;
  return _date(row, field);
}

Duration _dayTime(Map<String, dynamic> row, String field) {
  final value = _string(row, field);
  if (!RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d$').hasMatch(value)) {
    throw FormatException('$field ไม่ใช่เวลา HH:mm');
  }
  return parseDayTime(value);
}

T _enumValue<T extends Enum>(List<T> values, String name, String field) {
  for (final value in values) {
    if (value.name == name) return value;
  }
  throw FormatException('$field มีค่าที่ไม่รองรับ');
}

String _formatDate(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-'
    '${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}';
