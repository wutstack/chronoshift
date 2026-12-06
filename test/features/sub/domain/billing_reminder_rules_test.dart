import 'package:chronoshifts/features/sub/domain/billing_reminder_rules.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('assertValidReminderDays', () {
    test('null คือไม่เตือน ผ่าน', () {
      expect(() => assertValidReminderDays(null), returnsNormally);
    });

    test('0 คือเตือนวันที่ตัด ผ่าน ขอบบน 30 วันผ่าน', () {
      expect(() => assertValidReminderDays(0), returnsNormally);
      expect(() => assertValidReminderDays(7), returnsNormally);
      expect(() => assertValidReminderDays(30), returnsNormally);
    });

    test('ติดลบหรือเกิน 30 วัน โยน exception', () {
      for (final days in [-1, 31]) {
        expect(
          () => assertValidReminderDays(days),
          throwsA(
            isA<InvalidReminderDaysException>().having(
              (e) => e.days,
              'days',
              days,
            ),
          ),
          reason: '$days วัน',
        );
      }
    });

    test('ข้อความของ exception บอกค่าที่ผิด', () {
      expect(
        const InvalidReminderDaysException(31).toString(),
        'InvalidReminderDaysException(31 วัน)',
      );
    });
  });

  group('ค่าตั้งต้นของบริการ', () {
    test('บริการที่ไม่ได้ระบุ เตือนก่อน 1 วันและไม่รู้วันตัดเงินล่าสุด', () {
      final now = DateTime.utc(2026, 12, 6);
      final subscription = Subscription(
        id: 's1',
        name: 'Spotify',
        category: SubCategory.music,
        billingCycle: BillingCycle.monthly,
        price: 149,
        nextBillingDate: DateTime(2026, 12, 5),
        createdAt: now,
        updatedAt: now,
      );

      expect(defaultBillingReminderDays, 1);
      expect(subscription.reminderDays, 1);
      expect(subscription.lastBilledDate, isNull);
      expect(subscription.copyWith(reminderDays: null).reminderDays, isNull);
    });
  });
}
