import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/sub/domain/billing_countdown.dart';
import 'package:chronoshifts/features/sub/domain/billing_schedule.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';

/// บริการที่จะถูกตัดเงินเป็นรายการถัดไปพร้อมจำนวนวันที่เหลือ
class UpcomingSubscriptionCharge {
  const UpcomingSubscriptionCharge({
    required this.subscription,
    required this.days,
  });

  final Subscription subscription;
  final int days;
}

/// ตัวเลขสรุปบนการ์ดของ Lens Sub
class SubscriptionSummary {
  const SubscriptionSummary({
    required this.chargedThisMonth,
    required this.chargedItemCount,
    required this.averageDaily,
    required this.averageMonthly,
    required this.averageYearly,
    required this.yearlyTotal,
    required this.upcoming,
  });

  /// เงินที่ถูกตัดจริงในเดือนปฏิทินของ [today] ทั้งรอบที่ตัดไปแล้วและที่ยัง
  /// ไม่ถึง ของบริการที่ต่ออัตโนมัติ (ดู `_chargedThisMonth`)
  final double chargedThisMonth;

  /// จำนวนบริการที่มียอดถูกตัดในเดือนนี้ (ยอด > 0)
  final int chargedItemCount;

  /// ราคาต่อวันรวมของบริการรายวัน
  ///
  /// แต่ละรอบบิลแยกยอดของตัวเอง ไม่เกลี่ยข้ามรอบ เพราะรายปีที่หารสิบสอง
  /// ไม่ตรงกับเงินที่ออกจากกระเป๋าเดือนไหนเลย ยอดรวมข้ามรอบอยู่ที่
  /// [yearlyTotal] ที่เดียว
  final double averageDaily;

  /// ราคาต่อเดือนรวมของบริการรายเดือน
  final double averageMonthly;

  /// ราคาต่อปีรวมของบริการรายปี
  final double averageYearly;

  /// รายจ่ายทั้งปีของทุกบริการ ดู [yearlyCostOf]
  final double yearlyTotal;

  /// รอบบิลในอนาคตที่ใกล้ที่สุด หรือ null ถ้าทุกอันเลยกำหนดแล้ว
  final UpcomingSubscriptionCharge? upcoming;
}

/// สร้าง summary จากบริการที่ยังใช้งานอยู่เท่านั้น
///
/// คืน `null` เมื่อไม่มี active subscription เพื่อให้ presentation ซ่อนการ์ดได้
/// โดยไม่ต้องทำกติกาซ้ำใน widget
SubscriptionSummary? buildSubscriptionSummary(
  List<Subscription> subscriptions, {
  required DateTime today,
}) {
  final currentDay = dateOnly(today);
  final active = subscriptions
      .where((s) => s.status == SubscriptionStatus.active)
      .toList();
  if (active.isEmpty) return null;

  var chargedThisMonth = 0.0;
  var chargedItemCount = 0;
  var averageDaily = 0.0;
  var averageMonthly = 0.0;
  var averageYearly = 0.0;
  var yearlyTotal = 0.0;
  UpcomingSubscriptionCharge? upcoming;

  for (final subscription in active) {
    final charged = _chargedThisMonth(subscription, today: currentDay);
    chargedThisMonth += charged;
    if (charged > 0) chargedItemCount++;

    switch (subscription.billingCycle) {
      case BillingCycle.daily:
        averageDaily += subscription.price;
      case BillingCycle.monthly:
        averageMonthly += subscription.price;
      case BillingCycle.yearly:
        averageYearly += subscription.price;
    }
    yearlyTotal += yearlyCostOf(subscription.billingCycle, subscription.price);

    final days = daysUntilNextBilling(
      nextBillingDateOf(subscription, today: currentDay),
      today: currentDay,
    );
    if (days >= 0 && (upcoming == null || days < upcoming.days)) {
      upcoming = UpcomingSubscriptionCharge(
        subscription: subscription,
        days: days,
      );
    }
  }

  return SubscriptionSummary(
    chargedThisMonth: chargedThisMonth,
    chargedItemCount: chargedItemCount,
    averageDaily: averageDaily,
    averageMonthly: averageMonthly,
    averageYearly: averageYearly,
    yearlyTotal: yearlyTotal,
    upcoming: upcoming,
  );
}

/// ราคาต่อรอบเกลี่ยเป็นค่าเฉลี่ยต่อเดือน
double monthlyAverageOf(BillingCycle cycle, double price) => switch (cycle) {
  BillingCycle.daily => price * 30,
  BillingCycle.monthly => price,
  BillingCycle.yearly => price / 12,
};

/// ราคาต่อรอบคิดเป็นรายจ่ายทั้งปี
///
/// รายวันคูณ 365 ไม่ใช่ 30 × 12 เพราะยอดนี้บอกเงินที่ออกจริงในหนึ่งปี
/// ส่วน × 30 ของ [monthlyAverageOf] เป็นค่าประมาณของเดือนหนึ่งในฟอร์ม
double yearlyCostOf(BillingCycle cycle, double price) => switch (cycle) {
  BillingCycle.daily => price * 365,
  BillingCycle.monthly => price * 12,
  BillingCycle.yearly => price,
};

/// เงินของบริการนี้ที่ตกในเดือนปฏิทินของ [today]
///
/// ต่ออัตโนมัติ: นับทุกรอบในเดือนนี้ ทั้งที่ตัดไปแล้วและที่ยังไม่ถึง
/// ยอดของเดือนจึงไม่ลดลงหลังวันตัดเงินผ่านไป
/// (v1-dod-android-smoke.md ข้อสังเกต 1)
/// ปิดต่ออายุ: กติกาเดิมของ v1 ไม่รู้ว่ารอบที่เลยมาแล้วถูกตัดจริงหรือไม่
/// จึงนับเฉพาะรอบที่ยังไม่เลย
double _chargedThisMonth(
  Subscription subscription, {
  required DateTime today,
}) {
  if (renewsAutomatically(
    autoRenew: subscription.autoRenew,
    status: subscription.status,
  )) {
    return _renewingChargesThisMonth(subscription, today: today);
  }

  final nextBilling = dateOnly(subscription.nextBillingDate);

  if (subscription.billingCycle == BillingCycle.daily) {
    final start = nextBilling.isBefore(today) ? today : nextBilling;
    if (start.year != today.year || start.month != today.month) return 0;

    final monthEnd = DateTime(today.year, today.month + 1, 0);
    final inclusiveDays = monthEnd.difference(start).inDays + 1;
    return inclusiveDays > 0 ? subscription.price * inclusiveDays : 0;
  }

  final inCurrentMonth =
      nextBilling.year == today.year && nextBilling.month == today.month;
  final notOverdue = !nextBilling.isBefore(today);
  return inCurrentMonth && notOverdue ? subscription.price : 0;
}

double _renewingChargesThisMonth(
  Subscription subscription, {
  required DateTime today,
}) {
  final monthStart = DateTime(today.year, today.month);
  final monthEnd = DateTime(today.year, today.month + 1, 0);
  final first = billingOnOrAfter(
    subscription.nextBillingDate,
    subscription.billingCycle,
    monthStart,
  );
  if (first.isAfter(monthEnd)) return 0;

  // รายเดือนและรายปีมีได้รอบเดียวในหนึ่งเดือน รายวันตัดทุกวันจนจบเดือน
  if (subscription.billingCycle != BillingCycle.daily) {
    return subscription.price;
  }
  return subscription.price * (monthEnd.difference(first).inDays + 1);
}
