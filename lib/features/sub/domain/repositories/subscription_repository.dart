import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';

/// สัญญาของชั้นข้อมูลสำหรับบริการที่สมัครไว้
///
/// การอ่านคืนเป็น `Stream` ไม่ใช่ `Future` ตามกติกาเดียวกับทุก repository ใน
/// แอปนี้ — ให้ฐานข้อมูลเป็นตัวกระจายการเปลี่ยนแปลงเอง
abstract interface class SubscriptionRepository {
  /// บริการทั้งหมด เรียงตามเวลาที่สร้าง
  Stream<List<Subscription>> watchAll();

  /// สร้างบริการใหม่ คืนตัวที่สร้างพร้อม id และเวลาที่ตั้งให้แล้ว
  ///
  /// ไม่มีพารามิเตอร์ currency — v1 เก็บ THB เสมอ (ชั้นข้อมูลเป็นคนตั้งค่านี้
  /// ให้ ไม่ใช่ผู้เรียก)
  Future<Subscription> create({
    required String name,
    required SubCategory category,
    required BillingCycle billingCycle,
    required double price,
    required DateTime nextBillingDate,
    String payment,
    String account,
    bool autoRenew,
    String note,
    SubscriptionStatus status,

    /// key ของ Service icon หรือ `null` = ตัวอักษรตัวแรกของชื่อ
    String? icon,

    /// เตือนก่อนวันตัดเงินกี่วัน `null` = ไม่เตือน
    int? reminderDays,
  });

  /// บันทึกการแก้ไข (อัปเดต `updatedAt` ให้เอง)
  Future<void> update(Subscription subscription);

  Future<void> delete(String id);
}
