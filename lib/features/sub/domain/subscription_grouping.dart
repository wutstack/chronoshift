import 'package:chronoshifts/features/sub/domain/billing_countdown.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';

/// บริการที่แยกเป็นสองกลุ่มแล้ว ให้หน้า Sub วาดหัวข้อและตัวนับของตัวเอง
///
/// รูปแบบเดียวกับ `TaskGroup` ใน `features/space/domain/task_grouping.dart`
/// แต่ที่นี่ไม่มีแนวคิดกล่องเข้า จึงเป็นแค่ record สองฝั่งตรง ๆ
typedef SubscriptionGroups = ({
  List<Subscription> active,
  List<Subscription> cancelled,
});

/// แยกกลุ่ม "กำลังใช้งาน" กับ "ยกเลิกแล้ว" ตามดีไซน์ (`SubView` ใน `sub.jsx`)
///
/// กลุ่ม "กำลังใช้งาน" เรียงตามจำนวนวันที่เหลือน้อยไปมาก — บริการที่เลย
/// กำหนดมาแล้ว (จำนวนวันติดลบ) จึงอยู่บนสุดโดยอัตโนมัติเพราะเป็นค่าน้อยที่สุด
/// กลุ่ม "ยกเลิกแล้ว" ไม่เรียง เหมือนต้นแบบ
SubscriptionGroups groupSubscriptions(
  List<Subscription> subscriptions, {
  required DateTime today,
}) {
  final active =
      subscriptions.where((s) => s.status == SubscriptionStatus.active).toList()
        ..sort(
          (a, b) =>
              daysUntilNextBilling(a.nextBillingDate, today: today).compareTo(
                daysUntilNextBilling(b.nextBillingDate, today: today),
              ),
        );
  final cancelled = subscriptions
      .where((s) => s.status == SubscriptionStatus.cancelled)
      .toList();

  return (active: active, cancelled: cancelled);
}
