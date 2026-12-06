import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/sub/domain/billing_schedule.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';

/// บริการพร้อมจำนวนวันถึงวันตัดเงินรอบถัดไป — แถวของหมวดใกล้ตัดเงินบน Today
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
  });

  /// เงินที่ถูกตัดจริงในเดือนปฏิทินของ [today] ทั้งรอบที่ตัดไปแล้วและที่ยัง
  /// ไม่ถึง รวมรอบที่ตัดไปก่อนปิดต่ออายุหรือยกเลิก (ดู `_chargedThisMonth`)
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
}

/// สร้าง summary ของบริการทั้งหมด
///
/// ค่าเฉลี่ยและยอดทั้งปีนับเฉพาะบริการที่ยังใช้งานอยู่ ส่วนยอดที่ตัดจริงในเดือน
/// นี้นับบริการที่ยกเลิกแล้วด้วย ถ้ารอบที่ตัดไปแล้วก่อนยกเลิกอยู่ในเดือนนี้
/// (`Subscription.lastBilledDate`)
///
/// คืน `null` เมื่อไม่มีบริการที่ใช้งานอยู่และเดือนนี้ไม่มีเงินออกเลย เพื่อให้
/// presentation ซ่อนการ์ดได้โดยไม่ต้องทำกติกาซ้ำใน widget
SubscriptionSummary? buildSubscriptionSummary(
  List<Subscription> subscriptions, {
  required DateTime today,
}) {
  final currentDay = dateOnly(today);

  var hasActive = false;
  var chargedThisMonth = 0.0;
  var chargedItemCount = 0;
  var averageDaily = 0.0;
  var averageMonthly = 0.0;
  var averageYearly = 0.0;
  var yearlyTotal = 0.0;

  for (final subscription in subscriptions) {
    final charged = _chargedThisMonth(subscription, today: currentDay);
    chargedThisMonth += charged;
    if (charged > 0) chargedItemCount++;

    if (subscription.status != SubscriptionStatus.active) continue;
    hasActive = true;
    switch (subscription.billingCycle) {
      case BillingCycle.daily:
        averageDaily += subscription.price;
      case BillingCycle.monthly:
        averageMonthly += subscription.price;
      case BillingCycle.yearly:
        averageYearly += subscription.price;
    }
    yearlyTotal += yearlyCostOf(subscription.billingCycle, subscription.price);
  }
  if (!hasActive && chargedItemCount == 0) return null;

  return SubscriptionSummary(
    chargedThisMonth: chargedThisMonth,
    chargedItemCount: chargedItemCount,
    averageDaily: averageDaily,
    averageMonthly: averageMonthly,
    averageYearly: averageYearly,
    yearlyTotal: yearlyTotal,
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
/// รายเดือนและรายปี: รอบของชุดรอบบิลปัจจุบันที่ตกในเดือนนี้ (ดู
/// [_scheduledChargeThisMonth]) บวก [Subscription.lastBilledDate] อีกหนึ่ง
/// รอบเมื่ออยู่ในเดือนนี้และไม่ใช่วันเดียวกับรอบนั้น — ปิดต่ออายุหรือยกเลิกหลัง
/// โดนตัดเงินเดือนนี้ไปแล้ว ยอดของเดือนจึงยังนับเงินที่ออกไปจริง
///
/// รายวันคงกติกาเดิม ไม่ใช้ [Subscription.lastBilledDate]
double _chargedThisMonth(
  Subscription subscription, {
  required DateTime today,
}) {
  final active = subscription.status == SubscriptionStatus.active;
  if (subscription.billingCycle == BillingCycle.daily) {
    return active ? _dailyChargesThisMonth(subscription, today: today) : 0;
  }

  final scheduled = active
      ? _scheduledChargeThisMonth(subscription, today: today)
      : null;
  final lastBilled = subscription.lastBilledDate;
  final lastBilledCounts =
      lastBilled != null &&
      lastBilled.year == today.year &&
      lastBilled.month == today.month &&
      dateOnly(lastBilled) != scheduled;

  return (scheduled == null ? 0 : subscription.price) +
      (lastBilledCounts ? subscription.price : 0);
}

/// วันที่ชุดรอบบิลปัจจุบันของบริการรายเดือนหรือรายปีตัดเงินในเดือนนี้
/// `null` = ไม่นับรอบไหนในเดือนนี้
///
/// ต่ออัตโนมัติ: รอบในเดือนนี้ทั้งที่ตัดไปแล้วและที่ยังไม่ถึง ยอดของเดือนจึง
/// ไม่ลดลงหลังวันตัดเงินผ่านไป (v1-dod-android-smoke.md ข้อสังเกต 1)
/// ปิดต่ออายุ: กติกาเดิมของ v1 นับเฉพาะวันที่บันทึกไว้ถ้ายังไม่เลย เพราะ
/// ไม่รู้ว่ารอบที่เลยมาแล้วถูกตัดจริงหรือไม่ — รอบที่รู้ว่าตัดแล้วมาทาง
/// [Subscription.lastBilledDate] แทน
DateTime? _scheduledChargeThisMonth(
  Subscription subscription, {
  required DateTime today,
}) {
  if (renewsAutomatically(
    autoRenew: subscription.autoRenew,
    status: subscription.status,
  )) {
    final first = billingOnOrAfter(
      subscription.nextBillingDate,
      subscription.billingCycle,
      DateTime(today.year, today.month),
    );
    // รายเดือนและรายปีมีได้รอบเดียวในหนึ่งเดือน
    return first.isAfter(DateTime(today.year, today.month + 1, 0))
        ? null
        : first;
  }

  final nextBilling = dateOnly(subscription.nextBillingDate);
  final inCurrentMonth =
      nextBilling.year == today.year && nextBilling.month == today.month;
  return inCurrentMonth && !nextBilling.isBefore(today) ? nextBilling : null;
}

/// เงินของบริการรายวันในเดือนนี้
///
/// ต่ออัตโนมัติ: ทุกวันของเดือนตั้งแต่วันแรกที่ชุดรอบบิลเริ่มตัด ทั้งที่ตัดไป
/// แล้วและที่ยังไม่ถึง ปิดต่ออายุ: กติกาเดิมของ v1 นับตั้งแต่วันนี้หรือวันที่
/// บันทึกไว้ (ที่หลังกว่า) จนจบเดือน
double _dailyChargesThisMonth(
  Subscription subscription, {
  required DateTime today,
}) {
  final monthEnd = DateTime(today.year, today.month + 1, 0);
  final DateTime start;
  if (renewsAutomatically(
    autoRenew: subscription.autoRenew,
    status: subscription.status,
  )) {
    start = billingOnOrAfter(
      subscription.nextBillingDate,
      subscription.billingCycle,
      DateTime(today.year, today.month),
    );
  } else {
    final nextBilling = dateOnly(subscription.nextBillingDate);
    start = nextBilling.isBefore(today) ? today : nextBilling;
  }
  if (start.year != today.year || start.month != today.month) return 0;
  return subscription.price * (monthEnd.difference(start).inDays + 1);
}
