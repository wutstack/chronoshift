import 'package:chronoshifts/features/sub/domain/billing_reminder_rules.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'subscription.freezed.dart';

/// หมวดหมู่ของบริการ — เจ็ดหมวดตามต้นแบบ (`SUB_CATEGORIES` ใน data.jsx)
///
/// ชื่อค่าถูกเก็บลงฐานข้อมูลตรง ๆ ผ่าน `textEnum` เปลี่ยนชื่อค่าคือการ migrate
/// ข้อมูล ไม่ใช่ rename เฉย ๆ
enum SubCategory {
  entertain('บันเทิง'),
  music('เพลง'),
  work('ทำงาน'),
  cloud('คลาวด์/จัดเก็บ'),
  fitness('สุขภาพ/ฟิตเนส'),
  learn('เรียนรู้'),
  other('อื่น ๆ');

  const SubCategory(this.label);

  /// คำที่ผู้ใช้เห็น ตาม `SUB_CATEGORIES` ในต้นแบบ
  final String label;
}

/// รอบบิลของบริการ — ต้องมี `daily` ด้วยตามที่ ticket 10 ระบุไว้ ต่างจาก
/// `supabase/migrations/` เดิมที่มีแค่ monthly/yearly
enum BillingCycle {
  daily('รายวัน', '/วัน'),
  monthly('รายเดือน', '/เดือน'),
  yearly('รายปี', '/ปี');

  const BillingCycle(this.label, this.perUnit);

  /// คำที่ผู้ใช้เห็นตาม glossary "Billing cycle" ใน CONTEXT.md
  final String label;

  /// ต่อท้ายราคาบนการ์ด เช่น "฿40/วัน" — มาจาก `CYCLE[...].per` ในต้นแบบ
  final String perUnit;
}

enum SubscriptionStatus {
  active('กำลังใช้งาน'),
  cancelled('ยกเลิกแล้ว');

  const SubscriptionStatus(this.label);

  final String label;
}

/// บริการที่จ่ายเป็นรอบหนึ่งรายการ — Dart ล้วน ไม่รู้จัก drift หรือ Flutter
@freezed
abstract class Subscription with _$Subscription {
  const factory Subscription({
    required String id,
    required String name,
    required SubCategory category,
    required BillingCycle billingCycle,

    /// ราคาต่อรอบ ต้องไม่ติดลบ — กันไว้ที่ `assertValidPrice` ในชั้น domain
    required double price,

    /// วันตัดเงินรอบถัดไป — บังคับมีค่าเสมอเหมือน `events.endTime` เพราะ
    /// ticket 11/12 ต้องใช้คำนวณ "อีกกี่วัน" และยอดตัดเงินเดือนนี้
    required DateTime nextBillingDate,
    required DateTime createdAt,
    required DateTime updatedAt,

    /// เก็บ THB เสมอใน v1 — ฟอร์มไม่มีตัวเลือกสกุลเงิน (ต้นแบบให้เลือกสามสกุล
    /// แล้วบวกรวมกันในการ์ดสรุปซึ่งเป็นการบวกเลขผิด ตัดออกจนกว่าจะแยกยอดรวม
    /// รายสกุลได้จริงใน phase 2)
    @Default('THB') String currency,
    @Default('') String payment,
    @Default('') String account,
    @Default(true) bool autoRenew,
    @Default('') String note,
    @Default(SubscriptionStatus.active) SubscriptionStatus status,

    /// key ของบริการใน `serviceIconCatalog` หรือ `null` เมื่อใช้ตัวอักษรตัวแรก
    /// ของชื่อ (Service icon ใน CONTEXT.md)
    ///
    /// เก็บเป็นข้อความ ไม่ใช่ enum เพราะ key ที่แอปรุ่นนี้ไม่รู้จักต้องอ่านได้
    /// โดยไม่ล้ม (ซิงก์มาจากเครื่องที่แอปใหม่กว่า) — ไปแสดงเป็นตัวอักษรแทน
    String? icon,

    /// เตือนก่อนวันตัดเงินกี่วัน (0 = วันที่ตัด ถึง 30) `null` = ไม่เตือน
    /// ดู `assertValidReminderDays`
    @Default(defaultBillingReminderDays) int? reminderDays,

    /// วันตัดเงินล่าสุดที่รู้ว่าตัดไปแล้ว (วันที่ไม่มีเวลา) `null` = ไม่รู้
    ///
    /// [nextBillingDate] ช่องเดียวบอกได้แค่ชุดรอบบิลที่ใช้อยู่ พอผู้ใช้ปิดต่อ
    /// อายุหรือแก้วันที่ รอบที่ตัดไปแล้วของชุดเดิมจะหายไปจากยอดของเดือน ช่องนี้
    /// จำรอบนั้นไว้ ตั้งโดย `lastBilledDateAfterEdit` ตอนบันทึกเท่านั้น ไม่มี
    /// ช่องในฟอร์ม
    DateTime? lastBilledDate,
  }) = _Subscription;
}
