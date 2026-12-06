import 'package:chronoshifts/features/today/domain/today_digest.dart';
import 'package:flutter_test/flutter_test.dart';

import 'today_digest_test.dart' show at, digest, event, hm;

void main() {
  group('ความคืบหน้าของนัดถัดไป', () {
    test('นัดที่กำลังเกิด: ผ่านไปเท่าไหร่และเหลือเท่าไหร่', () {
      final next = digest(
        events: [event('ประชุม', start: hm(9), end: hm(23))],
        now: at(18, 10),
      ).nextEvent!;

      expect(next.length, hm(14));
      expect(next.elapsed, closeTo((9 * 60 + 10) / (14 * 60), 1e-9));
      expect(next.remaining, hm(4, 50));
    });

    test('นัดที่ยังไม่เริ่ม: ยังไม่ผ่านไปเลย เหลือเท่าความยาวทั้งนัด', () {
      final next = digest(
        events: [event('ลูกค้า', start: hm(10, 30), end: hm(12))],
        now: at(8, 12),
      ).nextEvent!;

      expect(next.elapsed, 0);
      expect(next.remaining, hm(1, 30));
    });

    test('นัดยาวศูนย์นาทีไม่หารด้วยศูนย์', () {
      final next = digest(
        events: [event('เตือน', start: hm(9), end: hm(9))],
        now: at(8),
      ).nextEvent!;

      expect(next.elapsed, 0);
      expect(next.remaining, Duration.zero);
    });
  });

  test('นัดที่ยังไม่จบ ไม่นับนัดที่จบไปแล้ว นัดที่กำลังเกิดนับด้วย', () {
    final result = digest(
      events: [
        event('เมื่อเช้า', start: hm(7), end: hm(8)),
        event('ตอนนี้', start: hm(8), end: hm(9)),
        event('บ่าย', start: hm(14), end: hm(15)),
      ],
      now: at(8, 12),
    );

    expect(
      [for (final item in result.upcomingEvents) item.event.title],
      ['ตอนนี้', 'บ่าย'],
    );
  });
}
