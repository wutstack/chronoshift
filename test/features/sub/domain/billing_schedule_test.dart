import 'package:chronoshifts/features/sub/domain/billing_schedule.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:flutter_test/flutter_test.dart';

final _stamp = DateTime.utc(2026);

Subscription _subscription({
  required DateTime saved,
  BillingCycle cycle = BillingCycle.monthly,
  bool autoRenew = true,
  SubscriptionStatus status = SubscriptionStatus.active,
  DateTime? lastBilled,
}) => Subscription(
  id: 's',
  name: 'Spotify',
  category: SubCategory.music,
  billingCycle: cycle,
  price: 149,
  nextBillingDate: saved,
  autoRenew: autoRenew,
  status: status,
  lastBilledDate: lastBilled,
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

  group('billingOnOrBefore', () {
    test('ยังไม่ถึงวันตั้งต้น ชุดนี้ยังไม่เคยตัดเงิน ได้ null', () {
      expect(
        billingOnOrBefore(
          DateTime(2026, 12, 20),
          BillingCycle.monthly,
          DateTime(2026, 12, 19),
        ),
        isNull,
      );
    });

    test('วันตั้งต้นคือวันนั้นพอดี ได้วันตั้งต้น', () {
      expect(
        billingOnOrBefore(
          DateTime(2026, 12, 5),
          BillingCycle.monthly,
          DateTime(2026, 12, 5),
        ),
        DateTime(2026, 12, 5),
      );
    });

    test('ระหว่างรอบ ได้รอบล่าสุดที่ผ่านมา', () {
      expect(
        billingOnOrBefore(
          DateTime(2026, 9, 5),
          BillingCycle.monthly,
          DateTime(2026, 12, 9),
        ),
        DateTime(2026, 12, 5),
      );
      expect(
        billingOnOrBefore(
          DateTime(2026, 9, 5),
          BillingCycle.monthly,
          DateTime(2026, 12, 4),
        ),
        DateTime(2026, 11, 5),
      );
    });

    test('ตรงวันตัดเงินของรอบหลัง ได้วันนั้น', () {
      expect(
        billingOnOrBefore(
          DateTime(2026, 9, 5),
          BillingCycle.monthly,
          DateTime(2026, 12, 5),
        ),
        DateTime(2026, 12, 5),
      );
    });

    test('ตั้งต้นวันที่ 31 รอบของเดือนสั้นเป็นวันสุดท้ายของเดือน', () {
      expect(
        billingOnOrBefore(
          DateTime(2026, 1, 31),
          BillingCycle.monthly,
          DateTime(2026, 3, 15),
        ),
        DateTime(2026, 2, 28),
      );
      expect(
        billingOnOrBefore(
          DateTime(2026, 1, 31),
          BillingCycle.monthly,
          DateTime(2026, 3, 31),
        ),
        DateTime(2026, 3, 31),
      );
    });

    test('รายปีข้ามปี ได้รอบของปีที่ผ่านมา', () {
      expect(
        billingOnOrBefore(
          DateTime(2024, 3, 2),
          BillingCycle.yearly,
          DateTime(2026, 1, 10),
        ),
        DateTime(2025, 3, 2),
      );
    });

    test('รายวัน รอบล่าสุดคือวันนั้นเอง', () {
      expect(
        billingOnOrBefore(
          DateTime(2026, 12),
          BillingCycle.daily,
          DateTime(2026, 12, 9),
        ),
        DateTime(2026, 12, 9),
      );
    });
  });

  group('lastBilledDateAfterEdit', () {
    // Spotify ฿149 รายเดือน ต่ออัตโนมัติ ตั้งต้น 5 ธ.ค.
    // (smoke ของ dod-followup 01)
    final spotify = _subscription(saved: DateTime(2026, 12, 5));
    final dec9 = DateTime(2026, 12, 9);

    test('ปิดต่ออายุหลังรอบที่ตัดไปแล้ว จำรอบนั้น', () {
      // ฟอร์มบันทึกวันที่บนจอ (5 ม.ค.) ทับวันตั้งต้นเดิม
      final after = spotify.copyWith(
        autoRenew: false,
        nextBillingDate: DateTime(2027, 1, 5),
      );

      expect(
        lastBilledDateAfterEdit(before: spotify, after: after, today: dec9),
        DateTime(2026, 12, 5),
      );
    });

    test('ยกเลิกบริการ จำรอบที่ตัดไปแล้ว', () {
      final after = spotify.copyWith(status: SubscriptionStatus.cancelled);

      expect(
        lastBilledDateAfterEdit(before: spotify, after: after, today: dec9),
        DateTime(2026, 12, 5),
      );
    });

    test('เปลี่ยนรอบบิล จำรอบล่าสุดของรอบบิลเดิม', () {
      final after = spotify.copyWith(
        billingCycle: BillingCycle.yearly,
        nextBillingDate: DateTime(2027, 1, 5),
      );

      expect(
        lastBilledDateAfterEdit(before: spotify, after: after, today: dec9),
        DateTime(2026, 12, 5),
      );
    });

    test('แก้วันที่ จำรอบล่าสุดของชุดเดิม', () {
      final after = spotify.copyWith(nextBillingDate: DateTime(2027, 1, 20));

      expect(
        lastBilledDateAfterEdit(before: spotify, after: after, today: dec9),
        DateTime(2026, 12, 5),
      );
    });

    test('ชุดเดิมตั้งต้นหลายเดือนก่อน จำรอบล่าสุดที่ไม่เลยวันนี้', () {
      final before = _subscription(saved: DateTime(2026, 6, 5));
      final after = before.copyWith(
        autoRenew: false,
        nextBillingDate: DateTime(2026, 12, 5),
      );

      expect(
        lastBilledDateAfterEdit(
          before: before,
          after: after,
          today: DateTime(2026, 12, 4),
        ),
        DateTime(2026, 11, 5),
      );
    });

    test('ชุดเดิมยังไม่ถึงรอบแรก ไม่แตะค่าเดิม', () {
      final before = _subscription(
        saved: DateTime(2026, 12, 20),
        lastBilled: DateTime(2026, 10),
      );
      final after = before.copyWith(autoRenew: false);

      expect(
        lastBilledDateAfterEdit(before: before, after: after, today: dec9),
        DateTime(2026, 10),
      );
      expect(
        lastBilledDateAfterEdit(
          before: _subscription(saved: DateTime(2026, 12, 20)),
          after: _subscription(saved: DateTime(2026, 12, 20), autoRenew: false),
          today: dec9,
        ),
        isNull,
      );
    });

    test('มีวันที่จำไว้แล้วที่ใหม่กว่า เก็บของเดิม', () {
      final before = spotify.copyWith(lastBilledDate: DateTime(2026, 12, 7));
      final after = before.copyWith(autoRenew: false);

      expect(
        lastBilledDateAfterEdit(before: before, after: after, today: dec9),
        DateTime(2026, 12, 7),
      );
    });

    test('มีวันที่จำไว้แล้วที่เก่ากว่า เก็บรอบที่ใหม่กว่า', () {
      final before = spotify.copyWith(lastBilledDate: DateTime(2026, 10, 5));
      final after = before.copyWith(autoRenew: false);

      expect(
        lastBilledDateAfterEdit(before: before, after: after, today: dec9),
        DateTime(2026, 12, 5),
      );
    });

    test('ชุดรอบบิลไม่เปลี่ยน (แก้แค่ชื่อหรือราคา) ไม่แตะค่าเดิม', () {
      final after = spotify.copyWith(name: 'Spotify Family', price: 279);

      expect(
        lastBilledDateAfterEdit(before: spotify, after: after, today: dec9),
        isNull,
      );
    });

    test('ชุดเดิมไม่ได้ต่ออัตโนมัติ ไม่แตะค่าเดิม (รวมเปิดต่ออายุกลับ)', () {
      final off = _subscription(
        saved: DateTime(2027, 1, 5),
        autoRenew: false,
        lastBilled: DateTime(2026, 12, 5),
      );

      expect(
        lastBilledDateAfterEdit(
          before: off,
          after: off.copyWith(autoRenew: true),
          today: dec9,
        ),
        DateTime(2026, 12, 5),
      );
      final cancelled = _subscription(
        saved: DateTime(2026, 12, 5),
        status: SubscriptionStatus.cancelled,
      );
      expect(
        lastBilledDateAfterEdit(
          before: cancelled,
          after: cancelled.copyWith(nextBillingDate: DateTime(2026, 12)),
          today: dec9,
        ),
        isNull,
      );
    });

    test('รายวันไม่ใช้ช่องนี้ ชุดเดิมรายวันไม่จำ', () {
      final daily = _subscription(
        saved: DateTime(2026, 12),
        cycle: BillingCycle.daily,
      );

      expect(
        lastBilledDateAfterEdit(
          before: daily,
          after: daily.copyWith(autoRenew: false),
          today: dec9,
        ),
        isNull,
      );
    });
  });
}
