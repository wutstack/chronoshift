import 'package:chronoshifts/features/sub/domain/billing_schedule.dart';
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
  DateTime? lastBilled,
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
  lastBilledDate: lastBilled,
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

    test('ปิดต่ออายุ นับเฉพาะรอบของเดือนนี้ที่ยังไม่เลย', () {
      // เดิมพิสูจน์ผ่านเทสต์ของบรรทัด "ตัดเงินถัดไป" เดี่ยวที่เอาออกใน
      // pop-bento ticket 09 กติกายอดเดือนนี้ยังเหมือนเดิม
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
            autoRenew: false,
          ),
          _subscription(
            id: 'next-month',
            cycle: BillingCycle.monthly,
            price: 50,
            nextBillingDate: DateTime(2026, 10, 2),
            autoRenew: false,
          ),
        ],
        today: DateTime(2026, 9, 12),
      )!;

      expect(summary.chargedThisMonth, 1200);
      expect(summary.chargedItemCount, 1);
    });

    test('ไม่นับบริการที่ยกเลิกทั้งยอดเดือนนี้และค่าเฉลี่ย', () {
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

  group('buildSubscriptionSummary กับวันตัดเงินล่าสุด', () {
    // ลำดับเหตุการณ์จาก smoke ของ dod-followup 01 — บริการรายเดือน
    // ต่ออัตโนมัติทั้งหมด ยอดธ.ค. ฿603
    final netflix = _subscription(
      id: 'netflix',
      cycle: BillingCycle.monthly,
      price: 419,
      nextBillingDate: DateTime(2026, 12, 4),
    );
    final icloud = _subscription(
      id: 'icloud',
      cycle: BillingCycle.monthly,
      price: 35,
      nextBillingDate: DateTime(2026, 12, 7),
    );
    final spotify = _subscription(
      id: 'spotify',
      cycle: BillingCycle.monthly,
      price: 149,
      nextBillingDate: DateTime(2026, 12, 5),
    );

    /// บันทึกแบบที่ฟอร์ม Subscription ทำเมื่อชุดรอบบิลเปลี่ยน: วันที่บนจอ
    /// (รอบถัดไป) กลายเป็นวันตั้งต้นใหม่ แล้วจำวันตัดเงินล่าสุดตามกติกา
    Subscription saveFromForm(
      Subscription before, {
      required bool autoRenew,
      required DateTime today,
    }) {
      final after = before.copyWith(
        autoRenew: autoRenew,
        nextBillingDate: nextBillingDateOf(before, today: today),
      );
      return after.copyWith(
        lastBilledDate: lastBilledDateAfterEdit(
          before: before,
          after: after,
          today: today,
        ),
      );
    }

    double chargedIn(List<Subscription> subscriptions, DateTime today) =>
        buildSubscriptionSummary(subscriptions, today: today)!.chargedThisMonth;

    test('ลำดับ Spotify: ปิด → ยัง ฿603, เปิดกลับ → ยัง ฿603, '
        'ม.ค. ไม่นับรอบ 5 ธ.ค. ซ้ำ', () {
      final dec9 = DateTime(2026, 12, 9);
      expect(chargedIn([netflix, spotify, icloud], dec9), 603);

      final off = saveFromForm(spotify, autoRenew: false, today: dec9);
      expect(off.nextBillingDate, DateTime(2027, 1, 5));
      expect(off.lastBilledDate, DateTime(2026, 12, 5));
      expect(chargedIn([netflix, off, icloud], dec9), 603);

      final backOn = saveFromForm(off, autoRenew: true, today: dec9);
      expect(backOn.nextBillingDate, DateTime(2027, 1, 5));
      expect(backOn.lastBilledDate, DateTime(2026, 12, 5));
      expect(chargedIn([netflix, backOn, icloud], dec9), 603);

      final jan1 = DateTime(2027);
      final january = buildSubscriptionSummary([
        netflix,
        backOn,
        icloud,
      ], today: jan1)!;
      expect(january.chargedThisMonth, 603);
      expect(january.chargedItemCount, 3);
    });

    test('ปิดต่ออายุค้างไว้ ม.ค. นับรอบ 5 ม.ค. ที่ยังไม่ถึง ไม่นับ 5 ธ.ค.', () {
      final off = saveFromForm(
        spotify,
        autoRenew: false,
        today: DateTime(2026, 12, 9),
      );

      expect(chargedIn([off], DateTime(2027, 1, 2)), 149);
    });

    test('ยกเลิกหลังโดนตัดเงิน ยังนับรอบนั้นในเดือนนี้ แต่ไม่นับค่าเฉลี่ย', () {
      final cancelled = spotify.copyWith(
        status: SubscriptionStatus.cancelled,
        lastBilledDate: DateTime(2026, 12, 5),
      );

      final summary = buildSubscriptionSummary([
        netflix,
        cancelled,
      ], today: DateTime(2026, 12, 9))!;
      expect(summary.chargedThisMonth, 568);
      expect(summary.chargedItemCount, 2);
      expect(summary.averageMonthly, 419);
      expect(summary.yearlyTotal, 419 * 12);
    });

    test(
      'มีแต่บริการที่ยกเลิกแล้วแต่เดือนนี้โดนตัดเงิน ยังมีสรุปให้เห็นยอด',
      () {
        final cancelled = spotify.copyWith(
          status: SubscriptionStatus.cancelled,
          lastBilledDate: DateTime(2026, 12, 5),
        );

        final december = buildSubscriptionSummary([
          cancelled,
        ], today: DateTime(2026, 12, 9))!;
        expect(december.chargedThisMonth, 149);
        expect(december.chargedItemCount, 1);
        expect(december.averageMonthly, 0);
        expect(
          buildSubscriptionSummary([cancelled], today: DateTime(2027, 1, 2)),
          isNull,
          reason: 'เดือนถัดไปไม่มีเงินออกและไม่มีบริการที่ใช้งาน',
        );
      },
    );

    test('วันตัดเงินล่าสุดอยู่เดือนอื่น ไม่นับ', () {
      final off = _subscription(
        id: 'off',
        cycle: BillingCycle.monthly,
        price: 149,
        nextBillingDate: DateTime(2027, 1, 5),
        autoRenew: false,
        lastBilled: DateTime(2026, 11, 5),
      );

      expect(chargedIn([off], DateTime(2026, 12, 9)), 0);
    });

    test('ตรงกับรอบที่ชุดปัจจุบันนับอยู่แล้ว ไม่นับซ้ำ', () {
      // ปิดต่ออายุในวันตัดเงินพอดี: วันตั้งต้นใหม่กับวันตัดเงินล่าสุดคือ 5 ธ.ค.
      final dec5 = DateTime(2026, 12, 5);
      final off = saveFromForm(spotify, autoRenew: false, today: dec5);
      expect(off.nextBillingDate, dec5);
      expect(off.lastBilledDate, dec5);

      expect(chargedIn([off], dec5), 149);
      expect(
        chargedIn([off], DateTime(2026, 12, 6)),
        149,
        reason: 'วันถัดมารอบของชุดเลยกำหนดแล้ว นับจากวันตัดเงินล่าสุดแทน',
      );

      final renewing = spotify.copyWith(lastBilledDate: dec5);
      expect(chargedIn([renewing], DateTime(2026, 12, 9)), 149);
    });

    test('ต่ออัตโนมัติที่ย้ายวันตัดเงินมาในเดือนเดียวกัน นับทั้งสองรอบ', () {
      final moved = spotify.copyWith(
        nextBillingDate: DateTime(2026, 12, 20),
        lastBilledDate: DateTime(2026, 12, 5),
      );

      expect(chargedIn([moved], DateTime(2026, 12, 9)), 298);
    });

    test('รายปีที่ปิดต่ออายุหลังตัดเงินเดือนนี้ ยังนับรอบนั้น', () {
      final yearly = _subscription(
        id: 'yearly',
        cycle: BillingCycle.yearly,
        price: 1290,
        nextBillingDate: DateTime(2027, 12, 3),
        autoRenew: false,
        lastBilled: DateTime(2026, 12, 3),
      );

      expect(chargedIn([yearly], DateTime(2026, 12, 9)), 1290);
    });

    test('รายวันคงกติกาเดิม ไม่ใช้วันตัดเงินล่าสุด', () {
      final daily = _subscription(
        id: 'daily',
        cycle: BillingCycle.daily,
        price: 10,
        nextBillingDate: DateTime(2026, 9, 20),
        autoRenew: false,
        lastBilled: DateTime(2026, 9, 5),
      );

      expect(chargedIn([daily], DateTime(2026, 9, 12)), 110);
      expect(
        buildSubscriptionSummary([
          daily.copyWith(status: SubscriptionStatus.cancelled),
        ], today: DateTime(2026, 9, 12)),
        isNull,
      );
    });
  });
}
