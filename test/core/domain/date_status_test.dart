import 'package:chronoshifts/core/domain/date_status.dart';
import 'package:flutter_test/flutter_test.dart';

final _today = DateTime(2026, 6, 9);

void main() {
  group('สถานะวันที่', () {
    test('ไม่มีวันที่ทั้งคู่เป็นไม่มีวันที่', () {
      expect(dateStatus(null, null, today: _today), DateStatus.none);
    });

    test('มีแค่วันเริ่มหรือวันจบ ใช้วันนั้นตัดสินสถานะ', () {
      expect(
        dateStatus(DateTime(2026, 6, 8), null, today: _today),
        DateStatus.overdue,
      );
      expect(
        dateStatus(null, DateTime(2026, 6, 10), today: _today),
        DateStatus.future,
      );
    });

    test('วันจบเท่ากับวันนี้ยังเป็นกำลังทำ', () {
      expect(
        dateStatus(DateTime(2026, 6), _today, today: _today),
        DateStatus.active,
      );
    });

    test('วันที่ข้างเดียวตรงกับวันนี้เป็นกำลังทำ', () {
      expect(
        dateStatus(_today, null, today: _today),
        DateStatus.active,
      );
      expect(
        dateStatus(null, _today, today: _today),
        DateStatus.active,
      );
    });

    test('ช่วงที่คร่อมวันนี้เป็นกำลังทำ', () {
      expect(
        dateStatus(DateTime(2026, 6, 8), DateTime(2026, 6, 10), today: _today),
        DateStatus.active,
      );
    });

    test('วันจบก่อนวันนี้เป็นเลยกำหนด', () {
      expect(
        dateStatus(DateTime(2026, 6), DateTime(2026, 6, 8), today: _today),
        DateStatus.overdue,
      );
    });

    test('วันเริ่มหลังวันนี้เป็นอนาคต', () {
      expect(
        dateStatus(DateTime(2026, 6, 10), DateTime(2026, 6, 14), today: _today),
        DateStatus.future,
      );
    });

    test('เปรียบเทียบเฉพาะวันไม่ขึ้นกับเวลา', () {
      expect(
        dateStatus(
          DateTime(2026, 6, 9, 23),
          DateTime(2026, 6, 9, 23),
          today: DateTime(2026, 6, 9, 8),
        ),
        DateStatus.active,
      );
    });
  });
}
