import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/subscription_summary.dart';
import 'package:flutter_test/flutter_test.dart';

final _createdAt = DateTime.utc(2026);

Subscription _subscription({
  required String id,
  required BillingCycle cycle,
  required double price,
  required DateTime nextBillingDate,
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

    test('รายวันที่รอบเลยมาแล้ว เริ่มนับจากวันนี้', () {
      final summary = buildSubscriptionSummary(
        [
          _subscription(
            id: 'daily',
            cycle: BillingCycle.daily,
            price: 10,
            nextBillingDate: DateTime(2026, 9),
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

    test('รายเดือนและรายปีคิดเต็มราคาเฉพาะรอบที่ยังไม่เลยและอยู่เดือนนี้', () {
      final summary = buildSubscriptionSummary(
        [
          _subscription(
            id: 'overdue',
            cycle: BillingCycle.monthly,
            price: 100,
            nextBillingDate: DateTime(2026, 9, 10),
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

    test('ค่าเฉลี่ยต่อเดือนเกลี่ย daily ×30, monthly ×1, yearly ÷12', () {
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

      expect(summary.averageMonthly, 600);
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
          ),
        ],
        today: DateTime(2026, 9, 12),
      )!;

      expect(summary.upcoming, isNull);
    });
  });
}
