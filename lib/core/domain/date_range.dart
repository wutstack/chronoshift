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
