import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/sub/domain/billing_countdown.dart';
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
    required this.averageMonthly,
    required this.upcoming,
  });

  /// เงินที่จะถูกตัดจริงในเดือนปฏิทินของ [today]
  final double chargedThisMonth;

  /// จำนวนบริการที่มียอดถูกตัดในเดือนนี้ (ยอด > 0)
  final int chargedItemCount;

  /// ค่าเฉลี่ยต่อเดือนหลังเกลี่ยรายวัน/รายปีแล้ว
  final double averageMonthly;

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
  var averageMonthly = 0.0;
  UpcomingSubscriptionCharge? upcoming;

  for (final subscription in active) {
    final charged = _chargedThisMonth(subscription, today: currentDay);
    chargedThisMonth += charged;
    if (charged > 0) chargedItemCount++;

    averageMonthly += monthlyAverageOf(
      subscription.billingCycle,
      subscription.price,
    );

    final days = daysUntilNextBilling(
      subscription.nextBillingDate,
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
    averageMonthly: averageMonthly,
    upcoming: upcoming,
  );
}

/// ราคาต่อรอบเกลี่ยเป็นค่าเฉลี่ยต่อเดือน
double monthlyAverageOf(BillingCycle cycle, double price) => switch (cycle) {
  BillingCycle.daily => price * 30,
  BillingCycle.monthly => price,
  BillingCycle.yearly => price / 12,
};

double _chargedThisMonth(
  Subscription subscription, {
  required DateTime today,
}) {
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
