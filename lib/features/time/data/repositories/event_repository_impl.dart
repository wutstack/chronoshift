import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/time/domain/conflict.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/domain/repositories/event_repository.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

/// อ่าน/เขียนนัดหมายผ่าน drift และแปลงแถวเป็น entity ของโดเมน
class EventRepositoryImpl implements EventRepository {
  EventRepositoryImpl(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  @override
  Stream<List<Event>> watchByDate(DateTime date) {
    // เรียงในฐานข้อมูล ไม่ใช่ในโดเมน — `HH:mm` เติมศูนย์หน้าเสมอ ลำดับตัวอักษร
    // จึงเท่ากับลำดับเวลา และเป็นการเรียงที่ไม่มีกติกาอะไรให้ตัดสินใจ
    final query = _db.select(_db.events)
      ..where((e) => e.eventDate.equalsValue(dateOnly(date)))
      ..orderBy([
        (e) => OrderingTerm.asc(e.startTime),
        (e) => OrderingTerm.asc(e.createdAt),
      ]);
    return query.watch().map((rows) => rows.map(_toEntity).toList());
  }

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
  }) async {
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
      createdAt: now,
      updatedAt: now,
    );

    await _db.into(_db.events).insert(_toRow(event));
    return event;
  }

  @override
  Future<void> update(Event event) async {
    await _db
        .update(_db.events)
        .replace(_toRow(event.copyWith(updatedAt: DateTime.now().toUtc())));
  }

  @override
  Future<void> delete(String id) async {
    await (_db.delete(_db.events)..where((e) => e.id.equals(id))).go();
  }

  Event _toEntity(EventRow row) => Event(
    id: row.id,
    title: row.title,
    date: row.eventDate,
    start: row.startTime,
    end: row.endTime,
    kind: row.kind,
    projectId: row.projectId,
    meetingLink: row.meetingLink,
    travelMinutes: row.travelMinutes,
    createdAt: row.createdAt.toUtc(),
    updatedAt: row.updatedAt.toUtc(),
  );

  EventRow _toRow(Event event) => EventRow(
    id: event.id,
    title: event.title,
    eventDate: dateOnly(event.date),
    startTime: event.start,
    endTime: event.end,
    kind: event.kind,
    projectId: event.projectId,
    meetingLink: event.meetingLink,
    travelMinutes: event.travelMinutes,
    createdAt: event.createdAt,
    updatedAt: event.updatedAt,
  );
}
