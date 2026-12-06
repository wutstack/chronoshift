/// กติกาของช่องเตือนรายบริการ (`Subscription.reminderDays`)
library;

/// เตือนก่อนวันตัดเงินกี่วันของบริการที่ไม่ได้ระบุ
///
/// ค่าเดียวกับค่าตั้งต้นของคอลัมน์ทั้ง Drift และ Supabase บริการเดิมก่อน v9
/// จึงเตือนเท่ากันทุกเครื่อง (`docs/notification-tickets/spec.md` หัวข้อ ข้อมูล)
const defaultBillingReminderDays = 1;

/// เตือนก่อนวันตัดเงินได้มากสุดกี่วัน ตรงกับ CHECK ฝั่ง Supabase
///
/// ศูนย์ได้ คือเตือน "วันที่ตัด" ส่วนไม่เตือนใช้ `null`
const maxBillingReminderDays = 30;

/// โยนเมื่อมีคนพยายามบันทึกจำนวนวันเตือนที่อยู่นอกช่วง
class InvalidReminderDaysException implements Exception {
  const InvalidReminderDaysException(this.days);

  final int days;

  @override
  String toString() => 'InvalidReminderDaysException($days วัน)';
}

/// จำนวนวันเตือนต้องเป็น `null` (ไม่เตือน) หรือ 0–30
///
/// Supabase มี CHECK ข้อนี้ ค่าที่หลุดไปจะซิงก์ไม่ขึ้นและค้าง `sync_pending`
/// ตลอด จึงกันตั้งแต่ชั้น domain แบบเดียวกับ `assertValidPrice`
void assertValidReminderDays(int? days) {
  if (days == null) return;
  if (days < 0 || days > maxBillingReminderDays) {
    throw InvalidReminderDaysException(days);
  }
}
