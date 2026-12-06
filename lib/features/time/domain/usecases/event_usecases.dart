import 'package:chronoshifts/core/domain/day_time.dart';
import 'package:chronoshifts/features/time/domain/conflict.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/domain/event_reminder_rules.dart';
import 'package:chronoshifts/features/time/domain/repositories/event_repository.dart';

/// เฝ้าดูนัดของวันหนึ่ง — ปล่อยค่าใหม่ทุกครั้งที่ข้อมูลของวันนั้นเปลี่ยน
class WatchEventsByDate {
  const WatchEventsByDate(this._repository);

  final EventRepository _repository;

  Stream<List<Event>> call(DateTime date) => _repository.watchByDate(date);
}

/// เฝ้าดูนัดของช่วงวันหนึ่ง (รวมวันแรกและวันสุดท้าย) เช่น ทั้งสัปดาห์
class WatchEventsBetween {
  const WatchEventsBetween(this._repository);

  final EventRepository _repository;

  Stream<List<Event>> call(DateTime from, DateTime to) =>
      _repository.watchBetween(from, to);
}

/// สร้างนัดใหม่
class CreateEvent {
  const CreateEvent(this._repository);

  final EventRepository _repository;

  Future<Event> call({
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
  }) {
    assertValidTimeRange(start, end);
    assertValidTravelMinutes(travelMinutes);
    assertValidReminderMinutes(reminderMinutes);
    return _repository.create(
      title: title.trim(),
      date: date,
      start: start,
      end: end,
      kind: kind,
      projectId: projectId,
      meetingLink: meetingLink.trim(),
      travelMinutes: travelMinutes,
      reminderMinutes: reminderMinutes,
      alarm: alarm,
    );
  }
}

/// บันทึกการแก้ไขนัด
class UpdateEvent {
  const UpdateEvent(this._repository);

  final EventRepository _repository;

  Future<void> call(Event event) {
    assertValidTimeRange(event.start, event.end);
    assertValidTravelMinutes(event.travelMinutes);
    assertValidReminderMinutes(event.reminderMinutes);
    return _repository.update(
      event.copyWith(
        title: event.title.trim(),
        meetingLink: event.meetingLink.trim(),
      ),
    );
  }
}

/// ลบนัดทิ้ง
class DeleteEvent {
  const DeleteEvent(this._repository);

  final EventRepository _repository;

  Future<void> call(String id) => _repository.delete(id);
}
