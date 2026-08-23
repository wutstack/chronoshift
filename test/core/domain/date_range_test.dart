import 'package:chronoshifts/core/domain/date_range.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('validateDateRange', () {
    test('ว่างทั้งคู่ หรือว่างข้างเดียว ถือว่าใช้ได้', () {
      expect(validateDateRange(null, null), isNull);
      expect(validateDateRange(DateTime(2026, 6, 9), null), isNull);
      expect(validateDateRange(null, DateTime(2026, 6, 9)), isNull);
    });

    test('วันจบหลังวันเริ่ม ใช้ได้', () {
      expect(
        validateDateRange(DateTime(2026, 6, 9), DateTime(2026, 6, 14)),
        isNull,
      );
    });

    test('วันจบเป็นวันเดียวกับวันเริ่ม ใช้ได้ (งานวันเดียว)', () {
      expect(
        validateDateRange(DateTime(2026, 6, 9), DateTime(2026, 6, 9)),
        isNull,
      );
    });

    test('วันจบมาก่อนวันเริ่ม ใช้ไม่ได้', () {
      expect(
        validateDateRange(DateTime(2026, 6, 14), DateTime(2026, 6, 9)),
        DateRangeError.endBeforeStart,
      );
    });
  });

  group('assertValidDateRange', () {
    test('ช่วงที่ใช้ได้ ไม่โยนอะไร', () {
      expect(
        () => assertValidDateRange(DateTime(2026, 6, 9), DateTime(2026, 6, 14)),
        returnsNormally,
      );
    });

    test('ช่วงที่ผิด โยน InvalidDateRangeException', () {
      expect(
        () => assertValidDateRange(DateTime(2026, 6, 14), DateTime(2026, 6, 9)),
        throwsA(isA<InvalidDateRangeException>()),
      );
    });

    test('ข้อความของ exception บอกสาเหตุ', () {
      const exception = InvalidDateRangeException(
        DateRangeError.endBeforeStart,
      );
      expect(exception.toString(), contains('endBeforeStart'));
    });
  });
}
