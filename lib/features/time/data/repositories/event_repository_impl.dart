import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/database/owner_scope.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/sync/domain/sync_write_notifier.dart';
import 'package:chronoshifts/features/time/domain/conflict.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/domain/event_reminder_rules.dart';
import 'package:chronoshifts/features/time/domain/repositories/event_repository.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

/// อ่าน/เขียนนัดหมายผ่าน drift และแปลงแถวเป็น entity ของโดเมน
class EventRepositoryImpl implements EventRepository {
  EventRepositoryImpl(
    this._db, {
    required this._activeOwner,
    this.syncWrites,
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final ActiveOwner _activeOwner;
  final SyncWriteNotifier? syncWrites;
  final Uuid _uuid;

  @override
  Stream<List<Event>> watchByDate(DateTime date) =>
      _watchWhere(_db.events.eventDate.equalsValue(dateOnly(date)));

  @override
  Stream<List<Event>> watchBetween(DateTime from, DateTime to) => _watchWhere(
    // วันที่เก็บเป็นข้อความ YYYY-MM-DD ลำดับของข้อความจึงตรงกับลำดับของวัน
    _db.events.eventDate.isBetweenValues(
      const DateOnlyConverter().toSql(dateOnly(from)),
      const DateOnlyConverter().toSql(dateOnly(to)),
    ),
  );

  /// นัดของเจ้าของปัจจุบันที่ยังไม่ถูกลบและตรง [dates] เรียงตามวันแล้วตาม
  /// เวลาเริ่ม โปรเจกต์ที่ถูกลบหรือเป็นของคนอื่นกลายเป็นกล่องเข้า
  Stream<List<Event>> _watchWhere(Expression<bool> dates) =>
      _activeOwner.bind((userId) {
    final query =
        _db.select(_db.events).join([
            leftOuterJoin(
              _db.projects,
              _db.projects.id.equalsExp(_db.events.projectId) &
                  ownedBy(_db.projects.userId, userId) &
                  _db.projects.deletedAt.isNull(),
            ),
          ])
          ..where(
            dates &
                ownedBy(_db.events.userId, userId) &
                _db.events.deletedAt.isNull(),
          )
          ..orderBy([
            OrderingTerm.asc(_db.events.eventDate),
            OrderingTerm.asc(_db.events.startTime),
            OrderingTerm.asc(_db.events.createdAt),
          ]);
    return query.watch().map(
      (rows) => rows
          .map(
            (result) => _toEntity(
              result.readTable(_db.events),
              visibleProjectId: result.readTableOrNull(_db.projects)?.id,
            ),
          )
          .toList(),
    );
  });

  @override
  Future<Event> create({
    required String title,
    required DateTime date,
    required Duration start,
    required Duration end,
    required EventKind kind,
    String? projectId,
    String meetingLink = '',
    int travelMinutes = defaultTravelMinutes,
    int? reminderMinutes = defaultEventReminderMinutes,
    bool alarm = false,
  }) async {
    final userId = _activeOwner.userId;
    await ensureProjectOwned(_db, projectId: projectId, userId: userId);
    final now = DateTime.now().toUtc();
    final event = Event(
      id: _uuid.v4(),
      title: title,
      date: dateOnly(date),
      start: start,
      end: end,
      kind: kind,
      projectId: projectId,
      meetingLink: meetingLink,
      travelMinutes: travelMinutes,
      reminderMinutes: reminderMinutes,
      alarm: alarm,
      createdAt: now,
      updatedAt: now,
    );

    // toCompanion(false) ส่ง null ไปตรง ๆ — แถวแบบ data class ถือ null เป็น
    // "ไม่ระบุ" แล้วใช้ค่าตั้งต้นของคอลัมน์ นัดที่ตั้งไม่เตือนจะกลายเป็น
    // เตือนก่อน 15 นาที
    await _db
        .into(_db.events)
        .insert(_toRow(event, userId: userId).toCompanion(false));
    syncWrites?.notify(userId);
    return event;
  }

  @override
  Future<void> update(Event event) async {
    final userId = _activeOwner.userId;
    await ensureProjectOwned(_db, projectId: event.projectId, userId: userId);
    final changed =
        await (_db.update(_db.events)..where(
              (e) =>
                  e.id.equals(event.id) &
                  ownedBy(e.userId, userId) &
                  e.deletedAt.isNull(),
            ))
            .write(
              _toRow(
                event.copyWith(updatedAt: DateTime.now().toUtc()),
                userId: userId,
              ).toCompanion(false),
            );
    if (changed == 0) {
      throw StateError('Event does not belong to the active owner.');
    }
    syncWrites?.notify(userId);
  }

  @override
  Future<void> delete(String id) async {
    final userId = _activeOwner.userId;
    final now = DateTime.now().toUtc();
    final changed =
        await (_db.update(_db.events)..where(
              (e) =>
                  e.id.equals(id) &
                  ownedBy(e.userId, userId) &
                  e.deletedAt.isNull(),
            ))
            .write(
              EventsCompanion(
                deletedAt: Value(now),
                updatedAt: Value(now),
                syncPending: const Value(true),
              ),
            );
    if (changed > 0) syncWrites?.notify(userId);
  }

  Event _toEntity(EventRow row, {String? visibleProjectId}) => Event(
    id: row.id,
    title: row.title,
    date: row.eventDate,
    start: row.startTime,
    end: row.endTime,
    kind: row.kind,
    projectId: visibleProjectId,
    meetingLink: row.meetingLink,
    travelMinutes: row.travelMinutes,
    reminderMinutes: row.reminderMinutes,
    alarm: row.alarm,
    createdAt: row.createdAt.toUtc(),
    updatedAt: row.updatedAt.toUtc(),
  );

  EventRow _toRow(Event event, {required String? userId}) => EventRow(
    id: event.id,
    userId: userId,
    title: event.title,
    eventDate: dateOnly(event.date),
    startTime: event.start,
    endTime: event.end,
    kind: event.kind,
    projectId: event.projectId,
    meetingLink: event.meetingLink,
    travelMinutes: event.travelMinutes,
    reminderMinutes: event.reminderMinutes,
    alarm: event.alarm,
    createdAt: event.createdAt,
    updatedAt: event.updatedAt,
    syncPending: true,
  );
}
