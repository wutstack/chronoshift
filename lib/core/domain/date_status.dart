/// สถานะของช่วงวันที่เมื่อเทียบกับวันนี้
enum DateStatus { active, overdue, future, none }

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
