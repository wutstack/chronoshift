import 'package:chronoshifts/features/sub/domain/billing_schedule.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:flutter_test/flutter_test.dart';

final _stamp = DateTime.utc(2026);

Subscription _subscription({
  required DateTime saved,
  BillingCycle cycle = BillingCycle.monthly,
  bool autoRenew = true,
  SubscriptionStatus status = SubscriptionStatus.active,
}) => Subscription(
  id: 's',
  name: 'Spotify',
  category: SubCategory.music,
  billingCycle: cycle,
  price: 149,
  nextBillingDate: saved,
  autoRenew: autoRenew,
  status: status,
  createdAt: _stamp,
  updatedAt: _stamp,
);

void main() {
  group('billingOnOrAfter', () {
    test('วันตั้งต้นยังไม่ถึง ได้วันตั้งต้นเอง', () {
      expect(
        billingOnOrAfter(
          DateTime(2026, 12, 20),
          BillingCycle.monthly,
          DateTime(2026, 12, 6),
        ),
        DateTime(2026, 12, 20),
      );
    });

    test('วันตั้งต้นคือวันนั้นพอดี ยังเป็นรอบนั้น', () {
      expect(
        billingOnOrAfter(
          DateTime(2026, 12, 5),
          BillingCycle.monthly,
          DateTime(2026, 12, 5),
        ),
        DateTime(2026, 12, 5),
      );
    });

    test('รายเดือนเลยมาหนึ่งวัน เลื่อนไปเดือนหน้า', () {
      expect(
        billingOnOrAfter(
          DateTime(2026, 12, 5),
          BillingCycle.monthly,
          DateTime(2026, 12, 6),
        ),
        DateTime(2027, 1, 5),
      );
    });

    test('รายเดือนเลยมาหลายเดือน ข้ามไปรอบแรกที่ยังไม่ถึง', () {
      expect(
        billingOnOrAfter(
          DateTime(2025, 3, 10),
          BillingCycle.monthly,
          DateTime(2026, 12, 6),
        ),
        DateTime(2026, 12, 10),
      );
      expect(
        billingOnOrAfter(
          DateTime(2025, 3),
          BillingCycle.monthly,
          DateTime(2026, 12, 6),
        ),
        DateTime(2027),
      );
    });

    test('วันที่ 31 ตัดวันสุดท้ายของเดือนที่สั้นกว่า แล้วกลับเป็น 31', () {
      final anchor = DateTime(2027, 1, 31);

      expect(
        billingOnOrAfter(anchor, BillingCycle.monthly, DateTime(2027, 2, 10)),
        DateTime(2027, 2, 28),
      );
      expect(
        billingOnOrAfter(anchor, BillingCycle.monthly, DateTime(2027, 3)),
        DateTime(2027, 3, 31),
        reason: 'นับจากวันตั้งต้นทุกรอบ ไม่ต่อจาก 28 ก.พ.',
      );
      expect(
        billingOnOrAfter(anchor, BillingCycle.monthly, DateTime(2027, 4, 2)),
        DateTime(2027, 4, 30),
      );
    });

    test('รายปีเลยมาแล้ว เลื่อนไปปีหน้า', () {
      expect(
        billingOnOrAfter(
          DateTime(2026, 3, 15),
          BillingCycle.yearly,
          DateTime(2026, 12, 6),
        ),
        DateTime(2027, 3, 15),
      );
      expect(
        billingOnOrAfter(
          DateTime(2024, 12, 20),
          BillingCycle.yearly,
          DateTime(2026, 12, 6),
        ),
        DateTime(2026, 12, 20),
      );
    });

    test('รายปีวันที่ 29 ก.พ. ปีที่ไม่มีวันนั้นตัด 28 ก.พ.', () {
      final anchor = DateTime(2028, 2, 29);

      expect(
        billingOnOrAfter(anchor, BillingCycle.yearly, DateTime(2028, 3)),
        DateTime(2029, 2, 28),
      );
      expect(
        billingOnOrAfter(anchor, BillingCycle.yearly, DateTime(2031, 3)),
        DateTime(2032, 2, 29),
      );
    });

    test('รายวันที่เลยมาแล้ว รอบถัดไปคือวันนั้นเอง', () {
      expect(
        billingOnOrAfter(
          DateTime(2026, 12),
          BillingCycle.daily,
          DateTime(2026, 12, 6),
        ),
        DateTime(2026, 12, 6),
      );
    });

    test('ไม่สนเวลาในวัน', () {
      expect(
        billingOnOrAfter(
          DateTime(2026, 12, 5, 23, 59),
          BillingCycle.monthly,
          DateTime(2026, 12, 5, 8),
        ),
        DateTime(2026, 12, 5),
      );
    });
  });

  group('nextBillingDateOf', () {
    final dec6 = DateTime(2026, 12, 6);

    test('ต่ออัตโนมัติ เลยวันตัดเงินแล้วเลื่อนไปรอบถัดไป', () {
      expect(
        nextBillingDateOf(
          _subscription(saved: DateTime(2026, 12, 5)),
          today: dec6,
        ),
        DateTime(2027, 1, 5),
      );
    });

    test('ปิดต่ออายุ ใช้วันที่บันทึกไว้แม้เลยมาแล้ว', () {
      expect(
        nextBillingDateOf(
          _subscription(saved: DateTime(2026, 12, 5), autoRenew: false),
          today: dec6,
        ),
        DateTime(2026, 12, 5),
      );
    });

    test('ยกเลิกแล้ว ไม่เลื่อนแม้เปิดต่ออัตโนมัติไว้', () {
      expect(
        nextBillingDateOf(
          _subscription(
            saved: DateTime(2026, 12, 5),
            status: SubscriptionStatus.cancelled,
          ),
          today: dec6,
        ),
        DateTime(2026, 12, 5),
      );
    });
  });

  group('upcomingBillingDate', () {
    test('ใช้กติกาเดียวกับ nextBillingDateOf กับค่าที่ยังไม่ได้บันทึก', () {
      final dec6 = DateTime(2026, 12, 6);
      final saved = DateTime(2026, 11, 30);

      for (final autoRenew in [true, false]) {
        for (final status in SubscriptionStatus.values) {
          expect(
            upcomingBillingDate(
              saved: saved,
              cycle: BillingCycle.monthly,
              autoRenew: autoRenew,
              status: status,
              today: dec6,
            ),
            nextBillingDateOf(
              _subscription(saved: saved, autoRenew: autoRenew, status: status),
              today: dec6,
            ),
            reason: 'autoRenew: $autoRenew, status: ${status.name}',
          );
        }
      }
    });
  });
}
