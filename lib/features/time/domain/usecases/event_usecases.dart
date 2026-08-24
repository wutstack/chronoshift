import 'package:chronoshifts/core/domain/day_time.dart';
import 'package:chronoshifts/features/time/domain/conflict.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/domain/repositories/event_repository.dart';

/// เฝ้าดูนัดของวันหนึ่ง — ปล่อยค่าใหม่ทุกครั้งที่ข้อมูลของวันนั้นเปลี่ยน
class WatchEventsByDate {
  const WatchEventsByDate(this._repository);

  final EventRepository _repository;

  Stream<List<Event>> call(DateTime date) => _repository.watchByDate(date);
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
  }) {
    assertValidTimeRange(start, end);
    assertValidTravelMinutes(travelMinutes);
    return _repository.create(
      title: title.trim(),
      date: date,
      start: start,
      end: end,
      kind: kind,
      projectId: projectId,
      meetingLink: meetingLink.trim(),
      travelMinutes: travelMinutes,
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
    return _repository.update(
      event.copyWith(
        title: event.title.trim(),
        meetingLink: event.meetingLink.trim(),
      ),
    );
  }
}

/// หานัดที่เวลาไม่ว่างทับกับนัดที่กำลังจะบันทึก คืน `null` ถ้าเวลาว่าง
///
/// อ่านนัดของวันนั้นมาหนึ่งครั้งด้วย `.first` ไม่ได้ subscribe ค้างไว้ เพราะนี่
/// คือคำถามที่ถามตอนกดบันทึกครั้งเดียว ไม่ใช่ข้อมูลที่ต้องอัปเดตตามบนจอ
class FindEventConflict {
  const FindEventConflict(this._repository);

  final EventRepository _repository;

  Future<Event?> call({
    required DateTime date,
    required BusySpan busy,
    String? excludeId,
  }) async {
    final sameDay = await _repository.watchByDate(date).first;
    return findConflict(
      date: date,
      busy: busy,
      excludeId: excludeId,
      others: sameDay,
    );
  }
}

/// ลบนัดทิ้ง
class DeleteEvent {
  const DeleteEvent(this._repository);

  final EventRepository _repository;

  Future<void> call(String id) => _repository.delete(id);
}
