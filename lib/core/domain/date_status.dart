/// สถานะของช่วงวันที่เมื่อเทียบกับวันนี้
enum DateStatus {
  active('กำลังทำ'),
  overdue('เลยกำหนด'),
  future('อนาคต'),
  none('ไม่มีวันที่');

  const DateStatus(this.label);

  /// คำที่ผู้ใช้เห็นและ screen reader อ่านออกเสียง ตาม glossary ใน CONTEXT.md
  ///
  /// อยู่ติดกับ enum แบบเดียวกับ `Lens` ใน core/lens.dart — เพิ่มสถานะใหม่แล้ว
  /// คอมไพเลอร์บังคับให้ใส่คำเอง ไม่ต้องไปตามแก้ที่ไฟล์อื่น
  final String label;
}

/// คืนสถานะของช่วงวันที่ โดยค่าที่หายไปใช้วันที่อีกฝั่งแทน
DateStatus dateStatus(
  DateTime? start,
  DateTime? end, {
  required DateTime today,
}) {
  if (start == null && end == null) return DateStatus.none;

  final effectiveStart = start ?? end!;
  final effectiveEnd = end ?? start!;
  final current = _dateOnly(today);

  if (_dateOnly(effectiveEnd).isBefore(current)) return DateStatus.overdue;
  if (_dateOnly(effectiveStart).isAfter(current)) return DateStatus.future;
  return DateStatus.active;
}

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);
