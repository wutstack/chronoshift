import 'package:chronoshifts/core/domain/date_shortcut.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // สัปดาห์ 30 พ.ย. (จันทร์) – 6 ธ.ค. 2569 (อาทิตย์) ปี ค.ศ. 2026
  final week = [for (var day = 30; day <= 36; day++) DateTime(2026, 11, day)];

  group('วันนี้ / พรุ่งนี้', () {
    for (final today in week) {
      test('วันนี้ ${today.toIso8601String()}', () {
        expect(shortcutRange(DateShortcut.today, today: today), (
          start: today,
          end: today,
        ));
        final tomorrow = DateTime(today.year, today.month, today.day + 1);
        expect(shortcutRange(DateShortcut.tomorrow, today: today), (
          start: tomorrow,
          end: tomorrow,
        ));
      });
    }

    test('ตัดเวลาของวันนี้ทิ้ง', () {
      final range = shortcutRange(
        DateShortcut.today,
        today: DateTime(2026, 12, 4, 23, 59),
      );
      expect(range, (start: DateTime(2026, 12, 4), end: DateTime(2026, 12, 4)));
    });

    test('พรุ่งนี้ข้ามเดือนและข้ามปี', () {
      expect(
        shortcutRange(DateShortcut.tomorrow, today: DateTime(2026, 11, 30)),
        (start: DateTime(2026, 12), end: DateTime(2026, 12)),
      );
      expect(
        shortcutRange(DateShortcut.tomorrow, today: DateTime(2026, 12, 31)),
        (start: DateTime(2027), end: DateTime(2027)),
      );
      expect(
        shortcutRange(DateShortcut.tomorrow, today: DateTime(2028, 2, 28)),
        (start: DateTime(2028, 2, 29), end: DateTime(2028, 2, 29)),
      );
    });
  });

  group('สุดสัปดาห์นี้', () {
    for (final today in week.take(6)) {
      test('จันทร์ถึงเสาร์ได้เสาร์–อาทิตย์ของสัปดาห์นี้ '
          '(${today.weekday})', () {
        expect(shortcutRange(DateShortcut.thisWeekend, today: today), (
          start: DateTime(2026, 12, 5),
          end: DateTime(2026, 12, 6),
        ));
      });
    }

    test('วันอาทิตย์คือวันนี้วันเดียว', () {
      final sunday = DateTime(2026, 12, 6);
      expect(shortcutRange(DateShortcut.thisWeekend, today: sunday), (
        start: sunday,
        end: sunday,
      ));
    });

    test('สุดสัปดาห์คร่อมเดือนและคร่อมปี', () {
      // พฤหัสบดี 29 ต.ค. 2026 → เสาร์ 31 ต.ค. – อาทิตย์ 1 พ.ย.
      expect(
        shortcutRange(DateShortcut.thisWeekend, today: DateTime(2026, 10, 29)),
        (start: DateTime(2026, 10, 31), end: DateTime(2026, 11)),
      );
      // พุธ 29 ธ.ค. 2027 → เสาร์ 1 ม.ค. – อาทิตย์ 2 ม.ค. 2028
      expect(
        shortcutRange(DateShortcut.thisWeekend, today: DateTime(2027, 12, 29)),
        (start: DateTime(2028), end: DateTime(2028, 1, 2)),
      );
    });
  });

  group('สัปดาห์หน้า', () {
    for (final today in week) {
      test('ทุกวันของสัปดาห์ได้จันทร์–อาทิตย์ถัดไป (${today.weekday})', () {
        expect(shortcutRange(DateShortcut.nextWeek, today: today), (
          start: DateTime(2026, 12, 7),
          end: DateTime(2026, 12, 13),
        ));
      });
    }

    test('ข้ามเดือน', () {
      expect(
        shortcutRange(DateShortcut.nextWeek, today: DateTime(2026, 11, 26)),
        (start: DateTime(2026, 11, 30), end: DateTime(2026, 12, 6)),
      );
    });

    test('ข้ามปี', () {
      expect(
        shortcutRange(DateShortcut.nextWeek, today: DateTime(2026, 12, 31)),
        (start: DateTime(2027, 1, 4), end: DateTime(2027, 1, 10)),
      );
      expect(
        shortcutRange(DateShortcut.nextWeek, today: DateTime(2026, 12, 27)),
        (start: DateTime(2026, 12, 28), end: DateTime(2027, 1, 3)),
      );
    });
  });

  test('โหมดวันเดียวมีแค่วันนี้กับพรุ่งนี้', () {
    expect(singleDayShortcuts, [DateShortcut.today, DateShortcut.tomorrow]);
  });
}
