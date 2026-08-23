import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
  });

  group('thaiDay', () {
    test('แสดงวันที่กับเดือนแบบย่อภาษาไทย', () {
      expect(thaiDay(DateTime(2026, 6, 9)), '9 มิ.ย.');
    });

    test('เดือนแรกและเดือนสุดท้ายของปี', () {
      expect(thaiDay(DateTime(2026)), '1 ม.ค.');
      expect(thaiDay(DateTime(2026, 12, 31)), '31 ธ.ค.');
    });

    test('ไม่เติมศูนย์นำหน้าวันที่', () {
      expect(thaiDay(DateTime(2026, 3, 5)), '5 มี.ค.');
    });
  });

  group('thaiRange', () {
    test('ไม่มีวันที่ทั้งคู่ คืน null', () {
      expect(thaiRange(null, null), isNull);
    });

    test('มีแค่วันเริ่ม หรือแค่วันจบ แสดงวันเดียว', () {
      expect(thaiRange(DateTime(2026, 6, 9), null), '9 มิ.ย.');
      expect(thaiRange(null, DateTime(2026, 6, 9)), '9 มิ.ย.');
    });

    test('วันเริ่มกับวันจบเป็นวันเดียวกัน แสดงครั้งเดียว', () {
      expect(thaiRange(DateTime(2026, 6, 9), DateTime(2026, 6, 9)), '9 มิ.ย.');
    });

    test('ช่วงในเดือนเดียวกัน ยุบชื่อเดือนเหลือครั้งเดียว', () {
      expect(
        thaiRange(DateTime(2026, 6, 9), DateTime(2026, 6, 14)),
        '9–14 มิ.ย.',
      );
    });

    test('ช่วงข้ามเดือน แสดงชื่อเดือนทั้งสองฝั่ง', () {
      expect(
        thaiRange(DateTime(2026, 5, 30), DateTime(2026, 6, 4)),
        '30 พ.ค. – 4 มิ.ย.',
      );
    });

    test('ช่วงข้ามปี ยังแสดงแบบเดียวกับข้ามเดือน (ไม่มีปีกำกับ ตามต้นแบบ)', () {
      expect(
        thaiRange(DateTime(2026, 12, 30), DateTime(2027, 1, 4)),
        '30 ธ.ค. – 4 ม.ค.',
      );
    });

    test('เดือนเดียวกันแต่คนละปี ต้องไม่ถูกยุบเป็นเดือนเดียว', () {
      expect(
        thaiRange(DateTime(2026, 6, 9), DateTime(2027, 6, 14)),
        '9 มิ.ย. – 14 มิ.ย.',
      );
    });
  });

  group('พ.ศ.', () {
    test('buddhistYear บวก 543 จากปี ค.ศ.', () {
      expect(buddhistYear(DateTime(2026, 6, 9)), 2569);
      expect(buddhistYear(DateTime(1999, 12, 31)), 2542);
    });

    test('thaiFullDate ลงท้ายด้วยปี พ.ศ.', () {
      expect(thaiFullDate(DateTime(2026, 6, 9)), '9 มิ.ย. 2569');
    });
  });

  group('thaiWeekday', () {
    test('คืนชื่อวันเต็มภาษาไทย', () {
      expect(thaiWeekday(DateTime(2026, 6, 9)), 'วันอังคาร');
      expect(thaiWeekday(DateTime(2026, 6, 14)), 'วันอาทิตย์');
    });
  });

  group('today', () {
    test('คืนวันปัจจุบันแบบตัดเวลาออก', () {
      final now = DateTime.now();
      final t = today();

      expect(t.year, now.year);
      expect(t.month, now.month);
      expect(t.day, now.day);
      expect(t.hour, 0);
      expect(t.minute, 0);
      expect(t.second, 0);
      expect(t.millisecond, 0);
    });
  });
}
