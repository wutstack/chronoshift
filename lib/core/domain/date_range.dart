/// กติกาของช่วงวันที่ ใช้ร่วมกันทั้งโปรเจกต์ งาน และนัดหมาย
///
/// `supabase/migrations/` มี CHECK ว่า `end_date >= start_date` ทุกตาราง
/// ถ้าปล่อยให้บันทึกค่าที่ผิดได้ตอนนี้ ข้อมูลชุดนั้นจะ sync ขึ้นไปไม่ได้
/// ตอนทำ phase 2 จึงกันตั้งแต่ชั้น domain ไม่ใช่แค่ปิดปุ่มใน UI
library;

/// สาเหตุที่ช่วงวันที่ใช้ไม่ได้
enum DateRangeError {
  /// วันจบมาก่อนวันเริ่ม
  endBeforeStart,
}

/// คืน `null` เมื่อช่วงวันที่ใช้ได้
///
/// ค่าที่ว่างข้างเดียวหรือว่างทั้งคู่ถือว่าใช้ได้
DateRangeError? validateDateRange(DateTime? start, DateTime? end) {
  if (start == null || end == null) return null;
  return end.isBefore(start) ? DateRangeError.endBeforeStart : null;
}

/// โยนเมื่อมีคนพยายามบันทึกช่วงวันที่ที่ผิดกติกา
class InvalidDateRangeException implements Exception {
  const InvalidDateRangeException(this.error);

  final DateRangeError error;

  @override
  String toString() => 'InvalidDateRangeException($error)';
}

/// เรียกก่อนบันทึกทุกครั้ง โยน [InvalidDateRangeException] ถ้าช่วงวันที่ผิด
void assertValidDateRange(DateTime? start, DateTime? end) {
  final error = validateDateRange(start, end);
  if (error != null) throw InvalidDateRangeException(error);
}

/// วันเริ่มกับวันจบที่ผู้ใช้กำลังเลือก ว่างข้างเดียวหรือทั้งคู่ได้
typedef DateRangeValue = ({DateTime? start, DateTime? end});

/// ช่องของช่วงวันที่ที่กำลังตั้งค่าอยู่
enum DateRangeField { start, end }

/// วันถัดไป [days] วันแบบนับตามปฏิทิน ไม่ใช่ 24 ชั่วโมง
DateTime addDays(DateTime day, int days) =>
    DateTime(day.year, day.month, day.day + days);

/// จำนวนวันของช่วงนับรวมทั้งวันเริ่มและวันจบ เช่น 3–8 ธ.ค. = 6 วัน
int daysInRange(DateTime start, DateTime end) =>
    DateTime.utc(end.year, end.month, end.day)
        .difference(DateTime.utc(start.year, start.month, start.day))
        .inDays +
    1;

/// ตั้งวันจบเป็น [day] ได้ไหม — วันจบมาก่อนวันเริ่มไม่ได้
bool canBeEnd(DateTime day, {required DateTime? start}) =>
    start == null || !day.isBefore(start);

/// แตะวัน [day] ระหว่างตั้งช่อง [field] ของช่วง [value]
///
/// - ตั้งวันเริ่ม: วันจบที่มาก่อนวันเริ่มใหม่ถูกล้าง ผู้ใช้เลือกใหม่ได้เลย
///   แล้วไปตั้งวันจบต่อ เพราะเกือบทุกครั้งคนเลือกวันเริ่มก่อนแล้วตามด้วยวันจบ
/// - ตั้งวันจบ: วันที่มาก่อนวันเริ่มเลือกไม่ได้ คืน `null`
({DateRangeValue value, DateRangeField next})? pickRangeDay(
  DateRangeValue value, {
  required DateRangeField field,
  required DateTime day,
}) {
  switch (field) {
    case DateRangeField.start:
      final end = value.end;
      final keepEnd = end != null && !end.isBefore(day);
      return (
        value: (start: day, end: keepEnd ? end : null),
        next: DateRangeField.end,
      );
    case DateRangeField.end:
      if (!canBeEnd(day, start: value.start)) return null;
      return (value: (start: value.start, end: day), next: DateRangeField.end);
  }
}
