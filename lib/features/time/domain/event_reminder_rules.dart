/// กติกาของช่องเตือนรายนัด (`Event.reminderMinutes`, `Event.alarm`)
///
/// อยู่ใน feature time ไม่ใช่ reminders เพราะเป็นข้อมูลของนัด entity ของนัด
/// ต้องรู้ค่าตั้งต้นนี้ และ reminders เป็นฝ่ายอ่านนัดอีกที
library;

/// นาทีที่เตือนก่อนนัดของนัดที่ไม่ได้ระบุ
///
/// ค่าเดียวกับค่าตั้งต้นของคอลัมน์ทั้ง Drift และ Supabase นัดเดิมก่อน v9 จึง
/// เตือนเท่ากันทุกเครื่อง (`docs/notification-tickets/spec.md` หัวข้อ ข้อมูล)
const defaultEventReminderMinutes = 15;

/// เตือนก่อนนัดได้น้อยสุดกี่นาที — ศูนย์ไม่มีความหมาย ไม่เตือนใช้ `null`
const minEventReminderMinutes = 1;

/// เตือนก่อนนัดได้มากสุดกี่นาที (หนึ่งวัน) ตรงกับ CHECK ฝั่ง Supabase
const maxEventReminderMinutes = 1440;

/// โยนเมื่อมีคนพยายามบันทึกนาทีเตือนที่อยู่นอกช่วง
class InvalidReminderMinutesException implements Exception {
  const InvalidReminderMinutesException(this.minutes);

  final int minutes;

  @override
  String toString() => 'InvalidReminderMinutesException($minutes นาที)';
}

/// นาทีเตือนต้องเป็น `null` (ไม่เตือน) หรือ 1–1440
///
/// Supabase มี CHECK ข้อนี้ ค่าที่หลุดไปจะซิงก์ไม่ขึ้นและค้าง `sync_pending`
/// ตลอด จึงกันตั้งแต่ชั้น domain แบบเดียวกับ `assertValidTravelMinutes`
void assertValidReminderMinutes(int? minutes) {
  if (minutes == null) return;
  if (minutes < minEventReminderMinutes || minutes > maxEventReminderMinutes) {
    throw InvalidReminderMinutesException(minutes);
  }
}
