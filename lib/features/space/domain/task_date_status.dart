/// กติกาสถานะของช่วงวันที่งานเมื่อเทียบกับวันนี้
///
/// รับวันปัจจุบันจากผู้เรียกเพื่อให้กติกาไม่ผูกกับนาฬิกาและทดสอบข้ามวันได้
enum DateStatus { active, overdue, future, none }

extension DateStatusX on DateStatus {
  String get label => switch (this) {
    DateStatus.active => 'กำลังทำ',
    DateStatus.overdue => 'เลยกำหนด',
    DateStatus.future => 'อนาคต',
    DateStatus.none => 'ไม่มีวันที่',
  };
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
