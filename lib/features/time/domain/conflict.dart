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

/// ช่วงที่สองช่วงทับกัน `null` เมื่อไม่ทับ (ต่อกันพอดีก็ไม่ทับ)
BusySpan? overlapOf(BusySpan a, BusySpan b) {
  final from = a.from > b.from ? a.from : b.from;
  final to = a.to < b.to ? a.to : b.to;
  return to > from ? (from: from, to: to) : null;
}

/// จำนวนนาทีที่สองช่วงทับกัน ศูนย์เมื่อไม่ทับ
int overlapMinutes(BusySpan a, BusySpan b) {
  final overlap = overlapOf(a, b);
  return overlap == null ? 0 : (overlap.to - overlap.from).inMinutes;
}

/// เวลาเดินทางของฝั่งไหนก็ตามทำให้นาทีที่ทับมากกว่าเวลานัดจริงทับกันไหม
///
/// ข้อความเตือนต้องบอก ไม่งั้นนัด 09:00–10:00 กับนัดออนไซต์ 10:00–11:00
/// ที่ "ทับกัน 30 นาที" จะอ่านไม่รู้เรื่องว่าทับตรงไหน
bool overlapIncludesTravel({
  required Duration start,
  required Duration end,
  required BusySpan busy,
  required Event other,
}) =>
    overlapMinutes(busy, other.busy) >
    overlapMinutes(
      (from: start, to: end),
      (from: other.start, to: other.end),
    );

/// ช่วงที่แถบตารางของวันวาดเป็นอย่างน้อย ถึงวันนั้นจะว่างหรือมีนัดน้อย
const BusySpan scheduleMinimum = (
  from: Duration(hours: 8),
  to: Duration(hours: 16),
);

/// ช่วงเวลาที่แถบตารางต้องวาด: เต็มชั่วโมงที่ครอบทุกช่วงใน [spans]
/// และ [atLeast] ถ้าส่งมา ไม่เลยขอบของวัน (00:00–24:00)
///
/// นัดที่อยู่นอกช่วงที่วาดจะหายไปจากแถบเงียบ ๆ ผู้ใช้จะเข้าใจว่าเวลานั้นว่าง
BusySpan scheduleWindow(Iterable<BusySpan> spans, {BusySpan? atLeast}) {
  final all = [?atLeast, ...spans];
  if (all.isEmpty) {
    throw ArgumentError.value(spans, 'spans', 'ต้องมีอย่างน้อยหนึ่งช่วง');
  }

  const hour = Duration(hours: 1);
  const dayEnd = Duration(hours: 24);
  final earliest = all.map((span) => span.from).reduce((a, b) => a < b ? a : b);
  final latest = all.map((span) => span.to).reduce((a, b) => a > b ? a : b);

  // เวลาเดินทางของนัดเช้ามืดทำให้ช่วงเริ่มก่อนเที่ยงคืนได้ วาดจากต้นวันพอ
  var from = earliest <= Duration.zero
      ? Duration.zero
      : Duration(hours: earliest.inHours);
  var to = Duration(hours: latest.inHours);
  if (to < latest) to += hour;
  if (to > dayEnd) to = dayEnd;

  // นัดยาวศูนย์นาทีก็ยังต้องมีที่ให้วาด
  if (to <= from) {
    to = from + hour > dayEnd ? dayEnd : from + hour;
    from = to - hour;
  }
  return (from: from, to: to);
}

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

/// นัดสองนัดในวันเดียวกันที่เวลาไม่ว่างทับกัน
///
/// `first` เริ่มก่อนหรือพร้อม `second` เสมอ `minutes` คือนาทีที่ช่วงไม่ว่าง
/// (รวมเวลาเดินทาง) ทับกัน และ `includesTravel` บอกว่าเวลาเดินทางทำให้ทับ
/// มากกว่าเวลานัดจริง ข้อความเตือนต้องบอกแบบเดียวกับในฟอร์มนัด
typedef ConflictPair = ({
  Event first,
  Event second,
  int minutes,
  bool includesTravel,
});

/// ทุกคู่นัดที่ชนกัน คู่ที่นัดแรกเริ่มก่อนมาก่อน
///
/// นัดสามใบที่ทับกันหมดเป็นสามคู่ ไม่ใช่หนึ่งกลุ่ม เพราะแต่ละคู่ทับกันคนละ
/// ช่วงคนละนาที นัดคนละวันไม่มีทางชนกัน (กติกาเดียวกับ [findConflict])
/// นัดที่เริ่มพร้อมกันคงลำดับที่ส่งมา (repository เรียงตามเวลาที่สร้าง)
List<ConflictPair> conflictPairs(List<Event> events) {
  final sorted = _byDateAndStart(events);
  return [
    for (var i = 0; i < sorted.length; i++)
      for (var j = i + 1; j < sorted.length; j++)
        if (dateOnly(sorted[i].date) == dateOnly(sorted[j].date) &&
            busyOverlaps(sorted[i].busy, sorted[j].busy))
          (
            first: sorted[i],
            second: sorted[j],
            minutes: overlapMinutes(sorted[i].busy, sorted[j].busy),
            includesTravel: overlapIncludesTravel(
              start: sorted[i].start,
              end: sorted[i].end,
              busy: sorted[i].busy,
              other: sorted[j],
            ),
          ),
  ];
}

/// วันที่มีนัดชนกันอย่างน้อยหนึ่งคู่ ใช้ติดป้าย "!" บนแถบสัปดาห์
Set<DateTime> conflictDays(List<Event> events) => {
  for (final pair in conflictPairs(events)) dateOnly(pair.first.date),
};

/// นัดที่ชนกับ [event] ทุกใบ เรียงตามลำดับของ [pairs] ซึ่งเรียงตามเวลาเริ่ม
/// อยู่แล้ว: นัดที่มาก่อน [event] (คู่ที่มันเป็นตัวหลัง) แล้วนัดที่มาทีหลัง
List<Event> conflictsOf(Event event, List<ConflictPair> pairs) => [
  for (final pair in pairs)
    if (pair.first.id == event.id)
      pair.second
    else if (pair.second.id == event.id)
      pair.first,
];

/// เรียงตามวัน แล้วตามเวลาเริ่ม ตัวที่เท่ากันคงลำดับเดิม
///
/// `sort` ของ Dart ไม่รับประกันลำดับของตัวที่เท่ากัน จึงใช้ตำแหน่งเดิมตัดสิน
/// ห้ามใช้ id ซึ่งเป็น uuid สุ่ม นัดที่สร้างทีหลังจะขึ้นก่อนแบบสุ่ม
/// (เจอใน smoke)
List<Event> _byDateAndStart(List<Event> events) {
  final indexed = [...events.indexed]
    ..sort((a, b) {
      final day = dateOnly(a.$2.date).compareTo(dateOnly(b.$2.date));
      if (day != 0) return day;
      final start = a.$2.start.compareTo(b.$2.start);
      return start != 0 ? start : a.$1.compareTo(b.$1);
    });
  return [for (final (_, event) in indexed) event];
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
