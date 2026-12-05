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

  group('daysInRange', () {
    test('นับรวมทั้งวันเริ่มและวันจบ', () {
      expect(daysInRange(DateTime(2026, 12, 3), DateTime(2026, 12, 8)), 6);
      expect(daysInRange(DateTime(2026, 12, 3), DateTime(2026, 12, 3)), 1);
    });

    test('ข้ามเดือน ข้ามปี และไม่สนเวลาในวัน', () {
      expect(daysInRange(DateTime(2026, 11, 30), DateTime(2026, 12, 6)), 7);
      expect(daysInRange(DateTime(2026, 12, 28), DateTime(2027, 1, 3)), 7);
      expect(
        daysInRange(DateTime(2026, 3, 28, 23), DateTime(2026, 3, 30, 1)),
        3,
      );
    });
  });

  group('pickRangeDay', () {
    final d3 = DateTime(2026, 12, 3);
    final d8 = DateTime(2026, 12, 8);
    final d10 = DateTime(2026, 12, 10);

    test('ตั้งวันเริ่มแล้วไปตั้งวันจบต่อ วันจบที่ยังใช้ได้คงไว้', () {
      final result = pickRangeDay(
        (start: d8, end: d10),
        field: DateRangeField.start,
        day: d3,
      )!;
      expect(result.value, (start: d3, end: d10));
      expect(result.next, DateRangeField.end);
    });

    test('วันเริ่มเท่ากับวันจบได้', () {
      final result = pickRangeDay(
        (start: d3, end: d8),
        field: DateRangeField.start,
        day: d8,
      )!;
      expect(result.value, (start: d8, end: d8));
    });

    test('วันเริ่มใหม่อยู่หลังวันจบ วันจบถูกล้างให้เลือกใหม่', () {
      final result = pickRangeDay(
        (start: d3, end: d8),
        field: DateRangeField.start,
        day: d10,
      )!;
      expect(result.value, (start: d10, end: null));
      expect(result.next, DateRangeField.end);
    });

    test('ตั้งวันจบไม่ก่อนวันเริ่ม แล้วอยู่ที่ช่องวันจบ', () {
      final result = pickRangeDay(
        (start: d3, end: null),
        field: DateRangeField.end,
        day: d8,
      )!;
      expect(result.value, (start: d3, end: d8));
      expect(result.next, DateRangeField.end);
      expect(
        pickRangeDay(
          (start: d3, end: d8),
          field: DateRangeField.end,
          day: d3,
        )!.value,
        (start: d3, end: d3),
      );
    });

    test('วันจบก่อนวันเริ่มเลือกไม่ได้', () {
      expect(
        pickRangeDay(
          (start: d8, end: null),
          field: DateRangeField.end,
          day: d3,
        ),
        isNull,
      );
      expect(canBeEnd(d3, start: d8), isFalse);
      expect(canBeEnd(d8, start: d8), isTrue);
    });

    test('ยังไม่มีวันเริ่ม วันจบเป็นวันไหนก็ได้', () {
      expect(
        pickRangeDay(
          (start: null, end: null),
          field: DateRangeField.end,
          day: d3,
        )!.value,
        (start: null, end: d3),
      );
      expect(canBeEnd(d3, start: null), isTrue);
    });
  });

  test('addDays นับตามปฏิทิน ข้ามเดือนและปี', () {
    expect(addDays(DateTime(2026, 12, 31), 1), DateTime(2027));
    expect(addDays(DateTime(2026, 3), -1), DateTime(2026, 2, 28));
  });
}
