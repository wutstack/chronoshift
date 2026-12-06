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

  group('thaiRangeOfYear', () {
    final today = DateTime(2026, 12, 4);
    String? range(DateTime? start, DateTime? end) =>
        thaiRangeOfYear(start, end, today: today);

    test('ไม่มีวันที่ทั้งคู่ คืน null', () {
      expect(range(null, null), isNull);
    });

    test('ปีนี้ไม่มีปีกำกับ เหมือน thaiRange', () {
      expect(range(DateTime(2026, 12, 3), DateTime(2026, 12, 8)), '3–8 ธ.ค.');
      expect(
        range(DateTime(2026, 11, 30), DateTime(2026, 12, 6)),
        '30 พ.ย. – 6 ธ.ค.',
      );
      expect(range(DateTime(2026, 12, 3), null), '3 ธ.ค.');
    });

    test('มีข้างเดียวในปีอื่น ใส่ปีให้วันนั้น', () {
      expect(range(DateTime(2027, 1, 4), null), '4 ม.ค. 2570');
      expect(range(null, DateTime(2027, 1, 4)), '4 ม.ค. 2570');
      expect(range(DateTime(2025, 1, 4), null), '4 ม.ค. 2568');
    });

    test('ทั้งช่วงอยู่ปีอื่น ใส่ปีครั้งเดียวท้ายช่วง', () {
      expect(
        range(DateTime(2027, 1, 3), DateTime(2027, 1, 8)),
        '3–8 ม.ค. 2570',
      );
      expect(
        range(DateTime(2027, 1, 30), DateTime(2027, 2, 4)),
        '30 ม.ค. – 4 ก.พ. 2570',
      );
      expect(range(DateTime(2027, 1, 4), DateTime(2027, 1, 4)), '4 ม.ค. 2570');
    });

    test('ข้ามปี ใส่ปีเฉพาะฝั่งที่ไม่ใช่ปีนี้', () {
      expect(
        range(DateTime(2026, 12, 28), DateTime(2027, 1, 3)),
        '28 ธ.ค. – 3 ม.ค. 2570',
      );
      expect(
        range(DateTime(2025, 12, 28), DateTime(2026, 1, 3)),
        '28 ธ.ค. 2568 – 3 ม.ค.',
      );
      expect(
        range(DateTime(2027, 12, 28), DateTime(2028, 1, 3)),
        '28 ธ.ค. 2570 – 3 ม.ค. 2571',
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

    test('หัวข้อของ Time ไม่มีคำว่า "วัน" นำหน้า ทุกวันในสัปดาห์', () {
      final week = [
        for (var day = 30; day <= 36; day++)
          thaiWeekdayName(DateTime(2026, 11, day)),
      ];
      expect(week, [
        'จันทร์',
        'อังคาร',
        'พุธ',
        'พฤหัสบดี',
        'ศุกร์',
        'เสาร์',
        'อาทิตย์',
      ]);
      expect(thaiWeekdayDay(DateTime(2026, 12, 4)), 'ศุกร์ 4');
    });
  });

  group('ข้อความของปฏิทิน', () {
    test('หัวคอลัมน์ไม่มีจุด เริ่มวันจันทร์', () {
      final week = [
        for (var day = 30; day <= 36; day++)
          thaiWeekdayNarrow(DateTime(2026, 11, day)),
      ];
      expect(week, ['จ', 'อ', 'พ', 'พฤ', 'ศ', 'ส', 'อา']);
    });

    test('หัวเดือนเป็นชื่อเต็มกับปี พ.ศ.', () {
      expect(thaiMonthYear(DateTime(2026, 12, 4)), 'ธันวาคม 2569');
    });

    test('ชื่อเดือนเต็มไม่มีปี', () {
      expect(thaiMonthName(DateTime(2026, 9, 12)), 'กันยายน');
      expect(thaiMonthName(DateTime(2027)), 'มกราคม');
    });

    test('วันที่สำหรับ screen reader มีชื่อวัน เดือนเต็ม และปี พ.ศ.', () {
      expect(
        thaiSpokenDate(DateTime(2026, 12, 3)),
        'วันพฤหัสบดีที่ 3 ธันวาคม 2569',
      );
    });

    test('วันที่พร้อมชื่อวัน ใส่ปีเฉพาะตอนไม่ใช่ปีนี้', () {
      final today = DateTime(2026, 12, 4);
      expect(
        thaiWeekdayDate(DateTime(2026, 12, 3), today: today),
        'พฤ. 3 ธ.ค.',
      );
      expect(
        thaiWeekdayDate(DateTime(2027), today: today),
        'ศ. 1 ม.ค. 2570',
      );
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
