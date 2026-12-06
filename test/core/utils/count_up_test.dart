import 'package:chronoshifts/core/utils/count_up.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('countUpText', () {
    test('ครบแล้วคืนข้อความเดิม', () {
      expect(countUpText('ค้าง 3 งาน', 1), 'ค้าง 3 งาน');
      expect(countUpText('ค้าง 3 งาน', 1.2), 'ค้าง 3 งาน');
    });

    test('เริ่มที่ศูนย์ ข้อความรอบตัวเลขไม่เปลี่ยน', () {
      expect(countUpText('ทำไปแล้ว 2 จาก 10 งาน', 0), 'ทำไปแล้ว 0 จาก 0 งาน');
      expect(
        countUpText('ค่าติดลบนับเป็นศูนย์ 8', -0.5),
        'ค่าติดลบนับเป็นศูนย์ 0',
      );
    });

    test('ตัวเลขทุกตัวนับตามสัดส่วนเดียวกัน ปัดเป็นจำนวนเต็ม', () {
      expect(countUpText('ทำไปแล้ว 2 จาก 10 งาน', 0.5), 'ทำไปแล้ว 1 จาก 5 งาน');
      expect(countUpText('80%', 0.26), '21%');
    });

    test('ยอดเงินคงจุลภาคคั่นหลักพันและทศนิยม', () {
      expect(countUpText('฿1,800', 0.5), '฿900');
      expect(countUpText('฿1,800', 0.75), '฿1,350');
      expect(countUpText('฿1,234,567', 1 / 3), '฿411,522');
      expect(countUpText('฿99.50', 0.5), '฿49.75');
      expect(countUpText('฿1,000.25', 0), '฿0.00');
    });

    test('เวลาคงเลขศูนย์นำหน้า', () {
      expect(countUpText('ถึง 23:00', 0), 'ถึง 00:00');
      expect(countUpText('ถึง 23:00', 0.5), 'ถึง 12:00');
      expect(countUpText('09:30', 0.2), '02:06');
      expect(countUpText('ถึง 23:45', 0.05), 'ถึง 01:02');
    });

    test('จุลภาคท้ายประโยคไม่ถูกนับเป็นตัวเลข', () {
      expect(countUpText('3, 4', 0), '0, 0');
      expect(countUpText('12,34', 0), '0,0');
    });
  });
}
