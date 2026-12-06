/// ปุ่มลัดของตัวเลือกวันที่ (`docs/done-tickets/pop-bento-tickets/spec.md` หัวข้อฟอร์มและตัวเลือก)
///
/// Dart ล้วน รับ "วันนี้" เป็นพารามิเตอร์เสมอ สัปดาห์เริ่มวันจันทร์แบบเดียวกับ
/// ปฏิทินของแอป
library;

import 'package:chronoshifts/core/domain/date_range.dart';

enum DateShortcut {
  today,
  tomorrow,

  /// เสาร์–อาทิตย์ของสัปดาห์นี้ ถ้าวันนี้เป็นวันอาทิตย์คือวันนี้วันเดียว
  thisWeekend,

  /// จันทร์–อาทิตย์ของสัปดาห์ถัดไป
  nextWeek,
}

/// ปุ่มลัดที่ใช้ได้ในโหมดวันเดียว ช่วงหลายวันไม่มีความหมายกับวันเดียว
const List<DateShortcut> singleDayShortcuts = [
  DateShortcut.today,
  DateShortcut.tomorrow,
];

/// ช่วงวันของปุ่มลัด [shortcut] เมื่อวันนี้คือ [today]
DateRangeValue shortcutRange(DateShortcut shortcut, {required DateTime today}) {
  final day = DateTime(today.year, today.month, today.day);
  // DateTime.weekday: จันทร์ = 1 … อาทิตย์ = 7
  final weekday = day.weekday;
  return switch (shortcut) {
    DateShortcut.today => (start: day, end: day),
    DateShortcut.tomorrow => (start: addDays(day, 1), end: addDays(day, 1)),
    DateShortcut.thisWeekend when weekday == DateTime.sunday => (
      start: day,
      end: day,
    ),
    DateShortcut.thisWeekend => (
      start: addDays(day, DateTime.saturday - weekday),
      end: addDays(day, DateTime.sunday - weekday),
    ),
    DateShortcut.nextWeek => (
      start: addDays(day, 8 - weekday),
      end: addDays(day, 14 - weekday),
    ),
  };
}
