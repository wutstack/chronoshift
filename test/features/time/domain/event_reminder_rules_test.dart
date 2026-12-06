import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/domain/event_reminder_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('assertValidReminderMinutes', () {
    test('null คือไม่เตือน ผ่าน', () {
      expect(() => assertValidReminderMinutes(null), returnsNormally);
    });

    test('ขอบล่าง 1 นาทีและขอบบน 1440 นาทีผ่าน', () {
      expect(() => assertValidReminderMinutes(1), returnsNormally);
      expect(() => assertValidReminderMinutes(15), returnsNormally);
      expect(() => assertValidReminderMinutes(1440), returnsNormally);
    });

    test('ศูนย์ ติดลบ หรือเกินหนึ่งวัน โยน exception', () {
      for (final minutes in [0, -5, 1441]) {
        expect(
          () => assertValidReminderMinutes(minutes),
          throwsA(
            isA<InvalidReminderMinutesException>().having(
              (e) => e.minutes,
              'minutes',
              minutes,
            ),
          ),
          reason: '$minutes นาที',
        );
      }
    });

    test('ข้อความของ exception บอกค่าที่ผิด', () {
      expect(
        const InvalidReminderMinutesException(0).toString(),
        'InvalidReminderMinutesException(0 นาที)',
      );
    });
  });

  group('ค่าตั้งต้นของนัด', () {
    test('นัดที่ไม่ได้ระบุ เตือนก่อน 15 นาทีและไม่ปลุก — เท่ากับคอลัมน์', () {
      final now = DateTime.utc(2026, 12, 6);
      final event = Event(
        id: 'e1',
        title: 'ประชุม',
        date: DateTime(2026, 12, 7),
        start: const Duration(hours: 9),
        end: const Duration(hours: 10),
        kind: EventKind.online,
        createdAt: now,
        updatedAt: now,
      );

      expect(defaultEventReminderMinutes, 15);
      expect(event.reminderMinutes, 15);
      expect(event.alarm, isFalse);
      expect(event.copyWith(reminderMinutes: null).reminderMinutes, isNull);
    });
  });
}
