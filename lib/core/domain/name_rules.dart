/// กติกาของชื่อที่บังคับกรอก ใช้ร่วมกันทุกฟอร์ม
library;

/// ตรงกับ `withLength(max: 120)` ของ `projects.name`
const projectNameMaxLength = 120;

/// ตรงกับ `withLength(max: 200)` ของ `tasks.title`
const taskTitleMaxLength = 200;

/// ตรงกับ `withLength(max: 200)` ของ `events.title`
const eventTitleMaxLength = 200;

/// ตรงกับ `withLength(max: 200)` ของ `subscriptions.name`
const subscriptionNameMaxLength = 200;

/// สาเหตุที่ชื่อใช้ไม่ได้
enum NameError {
  /// ว่าง หรือมีแต่ช่องว่าง
  empty,

  /// ยาวเกินที่คอลัมน์รับ
  tooLong,
}

/// คืน `null` เมื่อชื่อใช้ได้
///
/// นับด้วย `String.length` (UTF-16) เหมือน drift ห้ามใช้ `TextField.maxLength`
/// แทน เพราะมันนับตัวที่ตาเห็น: "ที่" เห็นตัวเดียวแต่นับ 3 หน่วย ชื่อไทยจึงผ่าน
/// ช่องกรอกไปได้ แล้วโดนปฏิเสธตอน insert ใน `unawaited()` รายการหายเงียบ ๆ
NameError? validateName(String raw, {required int maxLength}) {
  final name = raw.trim();
  if (name.isEmpty) return NameError.empty;
  return name.length > maxLength ? NameError.tooLong : null;
}
