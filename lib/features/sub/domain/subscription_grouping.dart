import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/sub/domain/billing_countdown.dart';
import 'package:chronoshifts/features/sub/domain/billing_schedule.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';

/// หัววันในหมวด "ตัดเงินถัดไป" แบ่งตามจำนวนวันถึงวันตัดเงิน
enum ChargeDayKind {
  /// วันตัดเงินผ่านไปแล้ว — มีได้เฉพาะบริการที่ปิดต่ออายุ เพราะบริการที่
  /// ต่ออัตโนมัติถูกเลื่อนไปรอบถัดไปเสมอ ([nextBillingDateOf])
  overdue,
  today,
  tomorrow,

  /// อีก 2 ถึง [chargeDaySoonDays] วัน
  soon,

  /// ไกลกว่า [chargeDaySoonDays] วัน บอกแค่วันที่
  later,
}

/// หัววันบอก "อีก N วัน" ได้ไกลสุดเท่านี้ ไกลกว่านี้นับวันเองไม่ไหวแล้ว
/// วันที่บอกได้ชัดกว่า
const chargeDaySoonDays = 7;

/// บริการที่ตัดเงินวันเดียวกัน — หนึ่งหัววันบนเส้นเวลาของหมวด "ตัดเงินถัดไป"
class ChargeDay {
  ChargeDay({
    required this.date,
    required this.days,
    required List<Subscription> subscriptions,
  }) : subscriptions = List.unmodifiable(subscriptions);

  /// วันตัดเงิน (ตัดเวลาออกแล้ว)
  final DateTime date;

  /// จำนวนวันจากวันนี้ ติดลบ = เลยกำหนดมาแล้วกี่วัน
  final int days;

  /// บริการของวันนี้ เรียงตามชื่อ
  final List<Subscription> subscriptions;

  ChargeDayKind get kind => switch (days) {
    < 0 => ChargeDayKind.overdue,
    0 => ChargeDayKind.today,
    1 => ChargeDayKind.tomorrow,
    <= chargeDaySoonDays => ChargeDayKind.soon,
    _ => ChargeDayKind.later,
  };
}

/// บริการที่จัดแล้วสำหรับหน้า Sub
///
/// - `upcoming` คือหมวด "ตัดเงินถัดไป": บริการที่กำลังใช้งานทุกตัว จัดเป็น
///   กลุ่มตามวันตัดเงินรอบถัดไป เรียงจากวันที่ใกล้ที่สุด ที่เลยกำหนดจึงอยู่บน
/// - `cancelled` คือหมวด "ยกเลิกแล้ว" ตามลำดับเดิม ไม่เรียง
typedef SubscriptionGroups = ({
  List<ChargeDay> upcoming,
  List<Subscription> cancelled,
});

/// แยกบริการเป็นหมวด "ตัดเงินถัดไป" กับ "ยกเลิกแล้ว"
///
/// วันตัดเงินมาจาก [nextBillingDateOf] ตัวเดียวกับยอดเดือนนี้และ Today
/// บริการที่ต่ออัตโนมัติจึงอยู่ที่รอบที่เลื่อนแล้ว รายวันที่ต่ออัตโนมัติอยู่
/// ใต้ "วันนี้" เสมอเพราะถูกตัดทุกวัน
///
/// รับ [today] เป็นพารามิเตอร์ ห้ามอ่านนาฬิกาเอง แอปถูกเปิดค้างข้ามคืนได้
SubscriptionGroups groupSubscriptions(
  List<Subscription> subscriptions, {
  required DateTime today,
}) {
  final day = dateOnly(today);
  final byDate = <DateTime, List<Subscription>>{};
  for (final subscription in subscriptions) {
    if (subscription.status != SubscriptionStatus.active) continue;
    final date = dateOnly(nextBillingDateOf(subscription, today: day));
    (byDate[date] ??= []).add(subscription);
  }

  final dates = byDate.keys.toList()..sort();
  return (
    upcoming: [
      for (final date in dates)
        ChargeDay(
          date: date,
          days: daysUntilNextBilling(date, today: day),
          // ชื่อก่อน แล้ว id — ลำดับของ repository เปลี่ยนตามการแก้ไขได้
          // วันเดียวกันจึงต้องเรียงด้วยค่าที่ผู้ใช้เห็น แบบเดียวกับ Today
          subscriptions: byDate[date]!
            ..sort((a, b) {
              final byName = a.name.compareTo(b.name);
              return byName != 0 ? byName : a.id.compareTo(b.id);
            }),
        ),
    ],
    cancelled: [
      for (final subscription in subscriptions)
        if (subscription.status == SubscriptionStatus.cancelled) subscription,
    ],
  );
}

/// คำบนหัววัน
///
/// - เลยกำหนด: `เลยกำหนด 3 วัน`
/// - วันนี้ / พรุ่งนี้ / อีก 2–7 วัน: `วันนี้ · ศ. 4 ธ.ค.`, `อีก 3 วัน · จ. 7 ธ.ค.`
/// - ไกลกว่านั้น: วันที่อย่างเดียว `18 ธ.ค.`
///
/// ใส่ปี พ.ศ. เมื่อวันตัดเงินไม่ใช่ปีของ [today] เช่น `15 มี.ค. 2570`
String chargeDayLabel(ChargeDay day, {required DateTime today}) {
  final date = thaiWeekdayDate(day.date, today: today);
  return switch (day.kind) {
    ChargeDayKind.overdue => 'เลยกำหนด ${-day.days} วัน',
    ChargeDayKind.today => 'วันนี้ · $date',
    ChargeDayKind.tomorrow => 'พรุ่งนี้ · $date',
    ChargeDayKind.soon => 'อีก ${day.days} วัน · $date',
    ChargeDayKind.later => thaiDayOfYear(day.date, today: today),
  };
}

/// คำอ่านของหัววันสำหรับ screen reader
///
/// ชื่อวันและเดือนเต็มพร้อมปีแทนตัวย่อ ("ศ." อ่านออกเสียงไม่ได้ความ)
/// และบอกวันที่ของหัว "เลยกำหนด" ด้วย ซึ่งบนจอไม่มีที่ให้
String chargeDaySpokenLabel(ChargeDay day) {
  final when = switch (day.kind) {
    ChargeDayKind.overdue => 'เลยกำหนด ${-day.days} วัน',
    ChargeDayKind.today => 'วันนี้',
    ChargeDayKind.tomorrow => 'พรุ่งนี้',
    ChargeDayKind.soon => 'อีก ${day.days} วัน',
    ChargeDayKind.later => null,
  };
  return [?when, thaiSpokenDate(day.date)].join(' ');
}
