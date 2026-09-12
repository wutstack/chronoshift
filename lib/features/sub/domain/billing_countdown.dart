import 'package:chronoshifts/core/utils/thai_date_format.dart';

/// จำนวนวันจนถึงวันตัดเงินรอบถัดไป — ติดลบแปลว่าเลยกำหนดมาแล้วกี่วัน
///
/// เทียบกันที่ระดับวันเหมือน `dateStatus` ใน `core/domain/date_status.dart`
/// รับ "วันนี้" เป็นพารามิเตอร์เสมอ ห้ามอ่านนาฬิกาเอง เพราะแอปถูกเปิดค้าง
/// ข้ามคืนได้
int daysUntilNextBilling(DateTime nextBillingDate, {required DateTime today}) =>
    dateOnly(nextBillingDate).difference(dateOnly(today)).inDays;

/// ป้ายข้อความของจำนวนวันที่เหลือ ตรงกับ `daysLabel` ในต้นแบบ (`sub.jsx`)
String billingCountdownLabel(int days) {
  if (days < 0) return 'เลยกำหนด';
  if (days == 0) return 'วันนี้';
  if (days == 1) return 'พรุ่งนี้';
  return 'อีก $days วัน';
}

/// ระดับความเตือนของชิปนับวัน — เกณฑ์ตาม `daysChipStyle` ในต้นแบบ
///
/// คนละกติกากับ `DateStatus` ใน `core/domain/date_status.dart` เพราะที่นั่น
/// เทียบช่วงวันที่เริ่ม–จบกับวันนี้ ส่วนที่นี่เทียบกับเลขจำนวนวันคงที่
/// (≤1 / ≤5) ไม่เกี่ยวกับช่วงวันที่เลย จึงแยกเป็นกติกาของตัวเอง ไม่ยัดเข้า
/// ของเดิม แต่สีของแต่ละระดับยังใช้ token สีเดียวกับ `DateStatus` ผ่าน
/// `AppTokens` (ต้นแบบก็ใช้ `STATUS.overdue`/`STATUS.future` ชุดเดียวกันนี้)
enum BillingReminderLevel { critical, warning, normal }

/// ตัดสินระดับความเตือนจากจำนวนวันที่เหลือ
BillingReminderLevel billingReminderLevelOf(int days) {
  if (days <= 1) return BillingReminderLevel.critical;
  if (days <= 5) return BillingReminderLevel.warning;
  return BillingReminderLevel.normal;
}
