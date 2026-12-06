import 'package:chronoshifts/core/domain/calendar_month.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('monthGrid', () {
    test('เริ่มวันจันทร์ ช่องก่อนวันที่ 1 ว่าง', () {
      // 1 ธ.ค. 2026 เป็นวันอังคาร
      final grid = monthGrid(DateTime(2026, 12, 17));
      expect(grid.first, isNull);
      expect(grid[1], DateTime(2026, 12));
      expect(grid.whereType<DateTime>().length, 31);
      expect(grid.whereType<DateTime>().last, DateTime(2026, 12, 31));
    });

    test('จำนวนช่องหาร 7 ลงตัว แถวสุดท้ายไม่ว่างทั้งแถว', () {
      for (var month = 1; month <= 24; month++) {
        final grid = monthGrid(DateTime(2026, month));
        expect(grid.length % 7, 0, reason: 'เดือน $month');
        expect(grid.sublist(grid.length - 7).any((d) => d != null), isTrue);
        expect(grid.take(7).any((d) => d != null), isTrue);
      }
    });

    test('เดือนที่วันที่ 1 เป็นวันจันทร์ไม่มีช่องว่างข้างหน้า', () {
      // 1 มิ.ย. 2026 เป็นวันจันทร์
      expect(monthGrid(DateTime(2026, 6)).first, DateTime(2026, 6));
    });

    test('กุมภาพันธ์ 28 วันที่เริ่มวันจันทร์มีสี่แถวพอดี', () {
      // 1 ก.พ. 2027 เป็นวันจันทร์
      final grid = monthGrid(DateTime(2027, 2));
      expect(grid.length, 28);
      expect(grid.every((d) => d != null), isTrue);
    });

    test('ปีอธิกสุรทิน', () {
      expect(
        monthGrid(DateTime(2028, 2)).whereType<DateTime>().last,
        DateTime(2028, 2, 29),
      );
    });

    test('ทุกวันอยู่ในคอลัมน์ของวันในสัปดาห์', () {
      final grid = monthGrid(DateTime(2026, 11));
      for (var i = 0; i < grid.length; i++) {
        final day = grid[i];
        if (day != null) expect(day.weekday, i % 7 + 1);
      }
    });
  });

  test('addMonths ข้ามปีทั้งสองทาง', () {
    expect(addMonths(DateTime(2026, 12, 31), 1), DateTime(2027));
    expect(addMonths(DateTime(2026, 1, 15), -1), DateTime(2025, 12));
    expect(addMonths(DateTime(2026, 3, 31), -1), DateTime(2026, 2));
  });

  group('weekOf', () {
    test('จันทร์ถึงอาทิตย์ ไม่ว่าวันที่ให้มาเป็นวันไหน', () {
      final expected = [
        for (var day = 30; day <= 36; day++) DateTime(2026, 11, day),
      ];
      for (final day in expected) {
        expect(weekOf(day), expected, reason: '$day');
      }
    });

    test('เวลาที่ติดมาถูกตัดออก', () {
      final week = weekOf(DateTime(2026, 12, 4, 23, 59));
      expect(week.first, DateTime(2026, 11, 30));
      expect(week.last, DateTime(2026, 12, 6));
    });

    test('สัปดาห์ข้ามปี', () {
      expect(weekOf(DateTime(2027)).first, DateTime(2026, 12, 28));
      expect(weekOf(DateTime(2027)).last, DateTime(2027, 1, 3));
    });

    test('sameWeek เทียบจากวันจันทร์', () {
      expect(sameWeek(DateTime(2026, 11, 30), DateTime(2026, 12, 6)), isTrue);
      expect(sameWeek(DateTime(2026, 12, 6), DateTime(2026, 12, 7)), isFalse);
    });
  });
}
