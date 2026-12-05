import 'dart:math';

import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';

/// รอบตัดเงินรอบแรกที่ไม่ก่อน [day] ในชุดรอบบิลที่เริ่มจาก [anchor]
///
/// ชุดรอบบิลคือ [anchor], [anchor] + 1 รอบ, + 2 รอบ, ... ถ้า [day] ยังไม่ถึง
/// [anchor] ได้ [anchor] เอง
///
/// รายเดือนและรายปีที่ตรงกับวันที่ไม่มีในเดือนนั้น (31 หรือ 29 ก.พ.) ตัดวัน
/// สุดท้ายของเดือน และนับจาก [anchor] ทุกรอบ ไม่ต่อจากรอบก่อน — 31 ม.ค. →
/// 28 ก.พ. → 31 มี.ค. ไม่ใช่ 28 มี.ค.
DateTime billingOnOrAfter(DateTime anchor, BillingCycle cycle, DateTime day) {
  final start = dateOnly(anchor);
  final target = dateOnly(day);
  if (!start.isBefore(target)) return start;

  final stepMonths = switch (cycle) {
    BillingCycle.daily => 0,
    BillingCycle.monthly => 1,
    BillingCycle.yearly => 12,
  };
  if (stepMonths == 0) return target;

  final monthsApart =
      (target.year - start.year) * 12 + target.month - start.month;
  final steps = monthsApart ~/ stepMonths;
  final candidate = _monthsAfter(start, steps * stepMonths);
  return candidate.isBefore(target)
      ? _monthsAfter(start, (steps + 1) * stepMonths)
      : candidate;
}

/// บริการนี้ถูกตัดเงินต่อเองทุกรอบหรือไม่ — ใช้กับค่าที่ยังไม่ได้บันทึกได้
bool renewsAutomatically({
  required bool autoRenew,
  required SubscriptionStatus status,
}) => autoRenew && status == SubscriptionStatus.active;

/// วันตัดเงินรอบถัดไป ณ [today] จากค่าในฟอร์มที่ยังไม่ได้บันทึก
///
/// กติกาเดียวกับ [nextBillingDateOf] ฟอร์มจะได้บอกจำนวนวันตรงกับการ์ด
DateTime upcomingBillingDate({
  required DateTime saved,
  required BillingCycle cycle,
  required bool autoRenew,
  required SubscriptionStatus status,
  required DateTime today,
}) => renewsAutomatically(autoRenew: autoRenew, status: status)
    ? billingOnOrAfter(saved, cycle, today)
    : dateOnly(saved);

/// วันตัดเงินรอบถัดไป ณ [today] ที่ใช้แสดงและคำนวณทุกที่
///
/// บริการที่กำลังใช้งานและเปิด "ต่ออัตโนมัติ" ถูกตัดเงินทุกรอบโดยผู้ใช้ไม่ต้อง
/// แก้วันที่เอง วันที่ที่บันทึกไว้จึงเป็นแค่วันตั้งต้นของชุดรอบบิล ถ้าเลยมา
/// แล้วให้เลื่อนตามรอบจนถึงวันนี้หรือหลังจากนั้น บริการที่ปิดต่ออายุหรือยกเลิก
/// แล้วใช้วันที่บันทึกไว้ตรง ๆ และขึ้น "เลยกำหนด" ได้ตามเดิม
///
/// คำนวณตอนอ่าน ไม่เขียนวันที่เลื่อนแล้วกลับลงฐานข้อมูล จึงไม่ต้องหาจังหวะ
/// เขียน และไม่เกิดการแก้ไขที่ผู้ใช้ไม่ได้ทำซึ่งจะไปชนกับ sync (ADR-0005)
DateTime nextBillingDateOf(
  Subscription subscription, {
  required DateTime today,
}) => upcomingBillingDate(
  saved: subscription.nextBillingDate,
  cycle: subscription.billingCycle,
  autoRenew: subscription.autoRenew,
  status: subscription.status,
  today: today,
);

/// [anchor] บวก [months] เดือน ถ้าเดือนปลายทางไม่มีวันที่นั้นใช้วันสุดท้าย
DateTime _monthsAfter(DateTime anchor, int months) {
  final month = DateTime(anchor.year, anchor.month + months);
  final lastDay = DateTime(month.year, month.month + 1, 0).day;
  return DateTime(month.year, month.month, min(anchor.day, lastDay));
}
