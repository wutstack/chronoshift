import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';

/// ช่วงเวลาที่นัดหนึ่งทำให้ "ไม่ว่าง" — แบบ half-open `[from, to)`
///
/// half-open เพราะนัดที่ต่อกันพอดี (จบ 10:00 แล้วเริ่ม 10:00) ไม่ถือว่าชน
/// ซึ่งเป็นตารางที่คนจัดกันจริง ๆ ถ้าใช้ช่วงปิดทั้งสองข้าง ผู้ใช้จะโดนเตือน
/// ทุกครั้งที่จดนัดติดกันตามปกติ
typedef BusySpan = ({Duration from, Duration to});

/// นัดหนึ่งนัดพร้อมนัดที่มันชนด้วย (`null` = ไม่ชนกับใคร)
typedef ConflictingEvent = ({Event event, Event? conflictWith});

/// เวลาเดินทางตั้งต้นของนัดออนไซต์ (นาที) ตามต้นแบบ
///
/// อยู่ที่เดียวเพราะค่านี้ต้องตรงกันทั้งค่าเริ่มต้นของ entity, ค่าที่ฟอร์มเติม
/// ให้นัดใหม่ และค่าที่ชั้นล่างใช้เมื่อไม่มีใครส่งมา — ถ้าเขียนกระจายกันแล้ววัน
/// หนึ่งแก้ไม่ครบ นัดจะได้เวลาเดินทางคนละค่ากันโดยไม่มีใครรู้
const defaultTravelMinutes = 30;

/// โยนเมื่อมีคนพยายามบันทึกเวลาเดินทางติดลบ
class InvalidTravelMinutesException implements Exception {
  const InvalidTravelMinutesException(this.minutes);

  final int minutes;

  @override
  String toString() => 'InvalidTravelMinutesException($minutes นาที)';
}

/// เวลาเดินทางต้องไม่ติดลบ (ศูนย์ได้ = ไม่ต้องเผื่อเวลาเดินทาง)
///
/// `supabase/migrations/` มี CHECK ข้อนี้ และค่าติดลบทำให้ [busySpan] คืนช่วงที่
/// เริ่ม *หลัง* เวลานัด ซึ่งไม่มีความหมายและทำให้การตรวจชนเพี้ยนเงียบ ๆ
void assertValidTravelMinutes(int minutes) {
  if (minutes < 0) throw InvalidTravelMinutesException(minutes);
}

/// ช่วงไม่ว่างของนัด — ออนไซต์กินเวลาเดินทางก่อนเวลานัดด้วย
///
/// รับค่าทีละตัวไม่ใช่รับ [Event] ทั้งก้อน เพราะตอนผู้ใช้กดบันทึกในฟอร์ม
/// นัดใบใหม่ยังไม่มี id และยังไม่ใช่ Event — แต่ต้องตรวจชนให้ได้แล้ว
BusySpan busySpan({
  required Duration start,
  required Duration end,
  required EventKind kind,
  required int travelMinutes,
}) => (
  from: kind == EventKind.onsite
      ? start - Duration(minutes: travelMinutes)
      : start,
  to: end,
);

extension EventBusy on Event {
  /// ช่วงไม่ว่างของนัดที่บันทึกไว้แล้ว
  BusySpan get busy => busySpan(
    start: start,
    end: end,
    kind: kind,
    travelMinutes: travelMinutes,
  );
}

/// สองช่วงทับกันไหม (half-open ทั้งคู่)
bool busyOverlaps(BusySpan a, BusySpan b) => a.from < b.to && b.from < a.to;

/// นัดตัวแรกใน [others] ที่อยู่วันเดียวกับ [date] และเวลาไม่ว่างทับกับ [busy]
/// คืน `null` ถ้าเวลาว่าง
///
/// เช็ก "วันเดียวกัน" ในนี้ ไม่ใช่ฝากให้คนเรียกกรองมาให้ — นัดคนละวันไม่มีทาง
/// ชนกันถึงเวลาบนหน้าปัดจะทับกัน และกติกาข้อนี้เป็นส่วนหนึ่งของนิยาม Conflict
/// ไม่ใช่เงื่อนไขนำเข้าที่ผู้เรียกต้องจำเอง
///
/// [excludeId] คือ id ของนัดที่กำลังแก้อยู่ ต้องข้ามไป ไม่งั้นการเลื่อนเวลานัด
/// เดิมทีละนาทีจะเจอว่า "ชนกับตัวเอง" ทุกครั้ง
Event? findConflict({
  required DateTime date,
  required BusySpan busy,
  required String? excludeId,
  required List<Event> others,
}) {
  final day = dateOnly(date);

  for (final other in others) {
    if (other.id == excludeId) continue;
    if (dateOnly(other.date) != day) continue;
    if (busyOverlaps(busy, other.busy)) return other;
  }
  return null;
}

/// ติดป้ายให้นัดแต่ละใบว่าชนกับใคร สำหรับวาดรายการของวัน
List<ConflictingEvent> withConflicts(List<Event> events) => [
  for (final event in events)
    (
      event: event,
      conflictWith: findConflict(
        date: event.date,
        busy: event.busy,
        excludeId: event.id,
        others: events,
      ),
    ),
];
