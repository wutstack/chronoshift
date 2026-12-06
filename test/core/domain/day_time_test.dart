import 'package:chronoshifts/core/domain/day_time.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('endWithinDay', () {
    test('บวกระยะเวลาเข้ากับเวลาเริ่ม', () {
      expect(
        endWithinDay(const Duration(hours: 9), const Duration(minutes: 90)),
        const Duration(hours: 10, minutes: 30),
      );
    });

    test('ไม่เลยสิ้นวัน เพราะนัดอยู่ในวันเดียวเสมอ', () {
      expect(
        endWithinDay(const Duration(hours: 23), const Duration(hours: 2)),
        lastDayTime,
      );
    });
  });

  group('fitsInDay', () {
    test('จบก่อนหรือตรง 23:59 ได้', () {
      expect(
        fitsInDay(const Duration(hours: 22), const Duration(hours: 1)),
        isTrue,
      );
      expect(
        fitsInDay(
          const Duration(hours: 23, minutes: 29),
          const Duration(minutes: 30),
        ),
        isTrue,
      );
    });

    test('ข้ามเที่ยงคืนไม่ได้ ไม่ตัดให้สั้นลงเงียบ ๆ', () {
      expect(
        fitsInDay(
          const Duration(hours: 23, minutes: 30),
          const Duration(minutes: 30),
        ),
        isFalse,
      );
      expect(
        fitsInDay(const Duration(hours: 23), const Duration(hours: 2)),
        isFalse,
      );
    });
  });

  group('wheelMinutes', () {
    test('ทีละ 5 นาที 12 ค่า', () {
      expect(wheelMinutes(const []), [
        0, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, //
      ]);
    });

    test('นาทีเดิมที่ไม่ลงทีละ 5 อยู่ในรายการ ไม่ถูกปัด เรียงตามลำดับ', () {
      final minutes = wheelMinutes(const [7, 59]);

      expect(minutes, containsAllInOrder([5, 7, 10]));
      expect(minutes.last, 59);
      expect(minutes, hasLength(14));
    });

    test('นาทีที่ลงทีละ 5 อยู่แล้วไม่ซ้ำ และค่านอกช่วงถูกทิ้ง', () {
      expect(wheelMinutes(const [10, 10, 60, -5]), hasLength(12));
    });
  });

  group('formatDayLength', () {
    test('ใช้คำที่สั้นที่สุดที่ยังอ่านรู้เรื่อง', () {
      expect(formatDayLength(const Duration(minutes: 30)), '30 นาที');
      expect(formatDayLength(const Duration(hours: 2)), '2 ชม.');
      expect(formatDayLength(const Duration(minutes: 90)), '1 ชม. 30 นาที');
      expect(formatDayLength(Duration.zero), '0 นาที');
    });
  });

  group('parseDayTime', () {
    test('อ่าน HH:mm เป็นระยะจากเที่ยงคืน', () {
      expect(parseDayTime('00:00'), Duration.zero);
      expect(parseDayTime('09:30'), const Duration(hours: 9, minutes: 30));
      expect(parseDayTime('23:59'), const Duration(hours: 23, minutes: 59));
    });

    test('ค่าที่อ่านไม่ออกต้องดัง ไม่ใช่กลืนเป็นเที่ยงคืน', () {
      // ถ้าคืน Duration.zero เงียบ ๆ นัดบ่ายสองจะกลายเป็นเที่ยงคืนบนจอ
      // โดยไม่มีใครรู้ว่าข้อมูลในฐานข้อมูลเสีย
      expect(() => parseDayTime(''), throwsFormatException);
      expect(() => parseDayTime('0930'), throwsFormatException);
      expect(() => parseDayTime('09:30:00'), throwsFormatException);
      expect(() => parseDayTime('เก้าโมง'), throwsFormatException);
    });
  });

  group('formatDayTime', () {
    test('เติมศูนย์หน้าเสมอ เพื่อให้เรียงตามตัวอักษรได้ตรงกับเรียงตามเวลา', () {
      expect(formatDayTime(Duration.zero), '00:00');
      expect(formatDayTime(const Duration(hours: 9)), '09:00');
      expect(formatDayTime(const Duration(hours: 14, minutes: 5)), '14:05');
    });

    test('ค่าติดลบวนกลับเป็นเวลาปลายวัน สำหรับเวลาเดินทางของ ticket 09', () {
      // นัด 00:15 ที่ต้องออกเดินทางก่อน 30 นาที = 23:45 ของเมื่อวาน
      expect(formatDayTime(const Duration(minutes: -15)), '23:45');
      expect(formatDayTime(const Duration(hours: 25)), '01:00');
    });

    test('แปลงไปกลับได้ค่าเดิม', () {
      for (final text in ['00:00', '07:45', '12:00', '23:59']) {
        expect(formatDayTime(parseDayTime(text)), text);
      }
    });
  });

  group('assertValidTimeRange', () {
    test('เวลาจบหลังเวลาเริ่ม หรือเท่ากัน ผ่าน', () {
      expect(
        () => assertValidTimeRange(
          const Duration(hours: 9),
          const Duration(hours: 10),
        ),
        returnsNormally,
      );
      // นัดยาวศูนย์นาทีไม่มีประโยชน์ แต่ก็ไม่ผิดกติกา — CHECK ของ schema
      // เขียนว่า >= ไม่ใช่ >
      expect(
        () => assertValidTimeRange(
          const Duration(hours: 9),
          const Duration(hours: 9),
        ),
        returnsNormally,
      );
    });

    test('เวลาจบมาก่อนเวลาเริ่ม โยน', () {
      expect(
        () => assertValidTimeRange(
          const Duration(hours: 10),
          const Duration(hours: 9),
        ),
        throwsA(isA<InvalidTimeRangeException>()),
      );
    });

    test('ข้อความของ exception บอกว่าผิดเรื่องอะไร', () {
      expect(
        const InvalidTimeRangeException().toString(),
        contains('เวลาจบมาก่อนเวลาเริ่ม'),
      );
    });
  });
}
