/// เวลาในหนึ่งวัน — ระยะห่างจากเที่ยงคืน ไม่ผูกกับวันที่และไม่มีโซนเวลา
///
/// ใช้ [Duration] ไม่ใช่คลาสใหม่ เพราะมันคือ "ระยะจากเที่ยงคืน" ตรงตัว และได้
/// การเทียบค่ากับการบวกลบมาฟรี — ticket 09 ต้องเอาเวลาเริ่มลบเวลาเดินทาง
/// ส่วน `TimeOfDay` ใช้ไม่ได้เพราะเป็นของ Flutter ซึ่งห้ามโผล่ในชั้น domain
library;

/// แปลงข้อความ `HH:mm` ที่เก็บในฐานข้อมูลเป็นเวลาในวัน
///
/// โยน [FormatException] เมื่ออ่านไม่ออก — ค่าในคอลัมน์นี้มาจากตัวเราเองเสมอ
/// ถ้าอ่านไม่ออกแปลว่าข้อมูลเสีย ซึ่งต้องดังไม่ใช่กลืนเป็นเที่ยงคืน
Duration parseDayTime(String value) {
  final parts = value.split(':');
  if (parts.length != 2) throw FormatException('เวลาไม่ใช่รูปแบบ HH:mm', value);

  final hour = int.parse(parts[0]);
  final minute = int.parse(parts[1]);
  return Duration(hours: hour, minutes: minute);
}

/// เวลาในวันเป็นข้อความ `HH:mm` ใช้ทั้งตอนเก็บลงฐานข้อมูลและตอนแสดงบนจอ
///
/// วนค่าให้อยู่ในกรอบ 24 ชั่วโมงเสมอ เพราะ ticket 09 จะเอาเวลาเริ่มลบเวลา
/// เดินทางแล้วอาจติดลบ ("นัด 00:15 ออกเดินทาง 30 นาที") ซึ่งต้องอ่านเป็น 23:45
String formatDayTime(Duration value) {
  final minutes = value.inMinutes % Duration.minutesPerDay;
  final wrapped = minutes < 0 ? minutes + Duration.minutesPerDay : minutes;
  final hour = wrapped ~/ Duration.minutesPerHour;
  final minute = wrapped % Duration.minutesPerHour;
  return '${hour.toString().padLeft(2, '0')}:'
      '${minute.toString().padLeft(2, '0')}';
}

/// โยนเมื่อมีคนพยายามบันทึกนัดที่เวลาจบมาก่อนเวลาเริ่ม
class InvalidTimeRangeException implements Exception {
  const InvalidTimeRangeException();

  @override
  String toString() => 'InvalidTimeRangeException(เวลาจบมาก่อนเวลาเริ่ม)';
}

/// เวลาจบต้องไม่มาก่อนเวลาเริ่ม (เท่ากันได้ = นัดที่ยาวศูนย์นาที)
///
/// คู่กับ `assertValidDateRange` ของช่วงวันที่ — `supabase/migrations/` มี CHECK
/// ทั้งสองข้อ ถ้าปล่อยให้บันทึกค่าที่ผิดได้ ข้อมูลชุดนั้นจะ sync ขึ้นไปไม่ได้
void assertValidTimeRange(Duration start, Duration end) {
  if (end < start) throw const InvalidTimeRangeException();
}
