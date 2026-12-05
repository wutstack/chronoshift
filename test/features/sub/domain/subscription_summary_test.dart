import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/subscription_summary.dart';
import 'package:flutter_test/flutter_test.dart';

final _createdAt = DateTime.utc(2026);

Subscription _subscription({
  required String id,
  required BillingCycle cycle,
  required double price,
  required DateTime nextBillingDate,
  bool autoRenew = true,
  SubscriptionStatus status = SubscriptionStatus.active,
}) => Subscription(
  id: id,
  name: 'บริการ $id',
  category: SubCategory.other,
  billingCycle: cycle,
  price: price,
  nextBillingDate: nextBillingDate,
  createdAt: _createdAt,
  updatedAt: _createdAt,
  autoRenew: autoRenew,
  status: status,
);

void main() {
  group('buildSubscriptionSummary', () {
    test('ไม่มีบริการที่ยังใช้งานอยู่ คืน null', () {
      final cancelled = _subscription(
        id: 'cancelled',
        cycle: BillingCycle.monthly,
        price: 100,
        nextBillingDate: DateTime(2026, 2, 10),
        status: SubscriptionStatus.cancelled,
      );

      expect(
        buildSubscriptionSummary([cancelled], today: DateTime(2026, 2)),
        isNull,
      );
      expect(buildSubscriptionSummary([], today: DateTime(2026, 2)), isNull);
    });

    test('รายวันนับแบบ inclusive จนถึงวันสุดท้ายของเดือน 28 วัน', () {
      final summary = buildSubscriptionSummary(
        [
          _subscription(
            id: 'daily',
            cycle: BillingCycle.daily,
            price: 10,
            nextBillingDate: DateTime(2026, 2),
          ),
        ],
        today: DateTime(2026, 2),
      )!;

      expect(summary.chargedThisMonth, 280);
      expect(summary.chargedItemCount, 1);
    });

    test('รายวันนับครบเดือน 30 และ 31 วัน', () {
      final april = buildSubscriptionSummary(
        [
          _subscription(
            id: 'april',
            cycle: BillingCycle.daily,
            price: 2,
            nextBillingDate: DateTime(2026, 4),
          ),
        ],
        today: DateTime(2026, 4),
      )!;
      final may = buildSubscriptionSummary(
        [
          _subscription(
            id: 'may',
            cycle: BillingCycle.daily,
            price: 2,
            nextBillingDate: DateTime(2026, 5),
          ),
        ],
        today: DateTime(2026, 5),
      )!;

      expect(april.chargedThisMonth, 60);
      expect(may.chargedThisMonth, 62);
    });

    test('รายวันที่ปิดต่ออายุและรอบเลยมาแล้ว เริ่มนับจากวันนี้', () {
      final summary = buildSubscriptionSummary(
        [
          _subscription(
            id: 'daily',
            cycle: BillingCycle.daily,
            price: 10,
            nextBillingDate: DateTime(2026, 9),
            autoRenew: false,
          ),
        ],
        today: DateTime(2026, 9, 12),
      )!;

      expect(summary.chargedThisMonth, 190, reason: '12–30 ก.ย. รวม 19 วัน');
    });

    test('รายวันเริ่มกลางเดือน นับจากรอบถัดไปจนจบเดือน', () {
      final summary = buildSubscriptionSummary(
        [
          _subscription(
            id: 'daily',
            cycle: BillingCycle.daily,
            price: 40,
            nextBillingDate: DateTime(2026, 9, 20),
          ),
        ],
        today: DateTime(2026, 9, 12),
      )!;

      expect(summary.chargedThisMonth, 440, reason: '20–30 ก.ย. รวม 11 วัน');
    });

    test('รอบเดือนหน้าของรายวันและรายเดือนคิดยอดเดือนนี้เป็นศูนย์', () {
      final summary = buildSubscriptionSummary(
        [
          _subscription(
            id: 'daily',
            cycle: BillingCycle.daily,
            price: 40,
            nextBillingDate: DateTime(2026, 10),
          ),
          _subscription(
            id: 'daily-manual',
            cycle: BillingCycle.daily,
            price: 40,
            nextBillingDate: DateTime(2026, 10),
            autoRenew: false,
          ),
          _subscription(
            id: 'monthly',
            cycle: BillingCycle.monthly,
            price: 419,
            nextBillingDate: DateTime(2026, 10, 2),
          ),
        ],
        today: DateTime(2026, 9, 12),
      )!;

      expect(summary.chargedThisMonth, 0);
      expect(summary.chargedItemCount, 0);
    });

    test('ปิดต่ออายุ: รายเดือน/รายปีคิดเฉพาะรอบที่ยังไม่เลยในเดือนนี้', () {
      final summary = buildSubscriptionSummary(
        [
          _subscription(
            id: 'overdue',
            cycle: BillingCycle.monthly,
            price: 100,
            nextBillingDate: DateTime(2026, 9, 10),
            autoRenew: false,
          ),
          _subscription(
            id: 'monthly',
            cycle: BillingCycle.monthly,
            price: 200,
            nextBillingDate: DateTime(2026, 9, 12),
          ),
          _subscription(
            id: 'yearly',
            cycle: BillingCycle.yearly,
            price: 1200,
            nextBillingDate: DateTime(2026, 9, 30),
          ),
        ],
        today: DateTime(2026, 9, 12),
      )!;

      expect(summary.chargedThisMonth, 1400);
      expect(summary.chargedItemCount, 2);
    });

    test('แยกยอดรายวัน รายเดือน รายปี และรายจ่ายทั้งปี', () {
      final summary = buildSubscriptionSummary(
        [
          _subscription(
            id: 'daily',
            cycle: BillingCycle.daily,
            price: 10,
            nextBillingDate: DateTime(2026, 9, 13),
          ),
          _subscription(
            id: 'monthly',
            cycle: BillingCycle.monthly,
            price: 200,
            nextBillingDate: DateTime(2026, 9, 20),
          ),
          _subscription(
            id: 'yearly',
            cycle: BillingCycle.yearly,
            price: 1200,
            nextBillingDate: DateTime(2026, 12),
          ),
        ],
        today: DateTime(2026, 9, 12),
      )!;

      // แต่ละรอบบิลไม่ถูกเกลี่ยมาปนในยอดของรอบอื่น
      expect(summary.averageDaily, 10);
      expect(summary.averageMonthly, 200);
      expect(summary.averageYearly, 1200);
      // รายวันทั้งปีคือ 365 วัน ไม่ใช่ 30 × 12
      expect(summary.yearlyTotal, 10 * 365 + 200 * 12 + 1200);
    });

    test('รายจ่ายต่อปีคือรายเดือน × 12 + รายปี เมื่อไม่มีรายวัน', () {
      // ตัวเลขจากหน้าจอจริงของเจ้าของงาน 2026-12-05
      final summary = buildSubscriptionSummary(
        [
          for (final (id, price) in const [('a', 80.0), ('b', 129.0)])
            _subscription(
              id: id,
              cycle: BillingCycle.monthly,
              price: price,
              nextBillingDate: DateTime(2026, 9, 20),
            ),
          _subscription(
            id: 'yearly',
            cycle: BillingCycle.yearly,
            price: 4188,
            nextBillingDate: DateTime(2027),
          ),
        ],
        today: DateTime(2026, 9, 12),
      )!;

      expect(summary.averageMonthly, 209);
      expect(summary.averageYearly, 4188);
      expect(summary.yearlyTotal, 209 * 12 + 4188);
    });

    test('ไม่มีบริการรายวันและรายปี ยอดของสองรอบนั้นเป็นศูนย์', () {
      final summary = buildSubscriptionSummary(
        [
          _subscription(
            id: 'monthly',
            cycle: BillingCycle.monthly,
            price: 200,
            nextBillingDate: DateTime(2026, 9, 20),
          ),
        ],
        today: DateTime(2026, 9, 12),
      )!;

      expect(summary.averageDaily, 0);
      expect(summary.averageYearly, 0);
      expect(summary.yearlyTotal, 2400);
    });

    test('ไม่นับบริการที่ยกเลิกทั้งยอดเดือนนี้ ค่าเฉลี่ย และรายการถัดไป', () {
      final summary = buildSubscriptionSummary(
        [
          _subscription(
            id: 'active',
            cycle: BillingCycle.monthly,
            price: 200,
            nextBillingDate: DateTime(2026, 9, 20),
          ),
          _subscription(
            id: 'cancelled',
            cycle: BillingCycle.daily,
            price: 999,
            nextBillingDate: DateTime(2026, 9, 13),
            status: SubscriptionStatus.cancelled,
          ),
        ],
        today: DateTime(2026, 9, 12),
      )!;

      expect(summary.chargedThisMonth, 200);
      expect(summary.averageMonthly, 200);
      expect(summary.yearlyTotal, 2400);
      expect(summary.upcoming?.subscription.id, 'active');
    });

    test('รายการถัดไปคือ active ที่วันตัดเงินไม่ติดลบและใกล้ที่สุด', () {
      final summary = buildSubscriptionSummary(
        [
          _subscription(
            id: 'overdue',
            cycle: BillingCycle.monthly,
            price: 100,
            nextBillingDate: DateTime(2026, 9, 10),
            autoRenew: false,
          ),
          _subscription(
            id: 'later',
            cycle: BillingCycle.yearly,
            price: 1200,
            nextBillingDate: DateTime(2026, 9, 30),
          ),
          _subscription(
            id: 'next',
            cycle: BillingCycle.daily,
            price: 40,
            nextBillingDate: DateTime(2026, 9, 13),
          ),
        ],
        today: DateTime(2026, 9, 12),
      )!;

      expect(summary.upcoming?.subscription.id, 'next');
      expect(summary.upcoming?.days, 1);
    });

    test('ถ้าทุก active เลยกำหนดแล้ว จะไม่มีรายการถัดไป', () {
      final summary = buildSubscriptionSummary(
        [
          _subscription(
            id: 'overdue',
            cycle: BillingCycle.monthly,
            price: 100,
            nextBillingDate: DateTime(2026, 9, 10),
            autoRenew: false,
          ),
        ],
        today: DateTime(2026, 9, 12),
      )!;

      expect(summary.upcoming, isNull);
    });
  });

  group('buildSubscriptionSummary กับบริการที่ต่ออัตโนมัติ', () {
    // สถานการณ์จาก v1-dod-android-smoke.md ข้อสังเกต 1 และ 2
    List<Subscription> dodServices() => [
      _subscription(
        id: 'spotify',
        cycle: BillingCycle.monthly,
        price: 149,
        nextBillingDate: DateTime(2026, 12, 5),
      ),
      _subscription(
        id: 'icloud',
        cycle: BillingCycle.monthly,
        price: 35,
        nextBillingDate: DateTime(2026, 12, 20),
      ),
    ];

    test('ยอดของเดือนไม่ลดลงหลังวันตัดเงินผ่านไป', () {
      final onChargeDay = buildSubscriptionSummary(
        dodServices(),
        today: DateTime(2026, 12, 5),
      )!;
      final dayAfter = buildSubscriptionSummary(
        dodServices(),
        today: DateTime(2026, 12, 6),
      )!;

      expect(onChargeDay.chargedThisMonth, 184);
      expect(dayAfter.chargedThisMonth, 184);
      expect(dayAfter.chargedItemCount, 2);
    });

    test('รายการถัดไปใช้วันที่เลื่อนแล้ว ไม่ใช่รอบที่ผ่านไป', () {
      final summary = buildSubscriptionSummary(
        [dodServices().first],
        today: DateTime(2026, 12, 6),
      )!;

      expect(summary.upcoming?.subscription.id, 'spotify');
      expect(summary.upcoming?.days, 30, reason: '6 ธ.ค. → 5 ม.ค.');
    });

    test('วันตั้งต้นอยู่หลายเดือนก่อน ยังนับรอบที่ตกในเดือนนี้', () {
      final summary = buildSubscriptionSummary(
        [
          _subscription(
            id: 'monthly',
            cycle: BillingCycle.monthly,
            price: 100,
            nextBillingDate: DateTime(2026, 3, 10),
          ),
          _subscription(
            id: 'yearly',
            cycle: BillingCycle.yearly,
            price: 1200,
            nextBillingDate: DateTime(2025, 12, 2),
          ),
          _subscription(
            id: 'yearly-other-month',
            cycle: BillingCycle.yearly,
            price: 999,
            nextBillingDate: DateTime(2025, 3, 2),
          ),
        ],
        today: DateTime(2026, 12, 20),
      )!;

      expect(summary.chargedThisMonth, 1300);
      expect(summary.chargedItemCount, 2);
    });

    test('รอบแรกอยู่เดือนหน้า เดือนนี้ยังเป็นศูนย์', () {
      final summary = buildSubscriptionSummary(
        [
          _subscription(
            id: 'monthly',
            cycle: BillingCycle.monthly,
            price: 100,
            nextBillingDate: DateTime(2027, 1, 2),
          ),
        ],
        today: DateTime(2026, 12, 20),
      )!;

      expect(summary.chargedThisMonth, 0);
    });

    test('รายวันนับทุกวันของเดือนตั้งแต่วันเริ่ม รวมวันที่ผ่านไปแล้ว', () {
      double charged(DateTime start) => buildSubscriptionSummary(
        [
          _subscription(
            id: 'daily',
            cycle: BillingCycle.daily,
            price: 10,
            nextBillingDate: start,
          ),
        ],
        today: DateTime(2026, 9, 12),
      )!.chargedThisMonth;

      expect(charged(DateTime(2026, 9)), 300, reason: '1–30 ก.ย.');
      expect(charged(DateTime(2026, 8, 20)), 300, reason: 'เริ่มก่อนเดือนนี้');
      expect(charged(DateTime(2026, 9, 5)), 260, reason: '5–30 ก.ย.');
      expect(charged(DateTime(2026, 9, 20)), 110, reason: '20–30 ก.ย.');
    });
  });
}
