import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// สั่นเบา ๆ ตอนผู้ใช้เลือกอะไรสักอย่าง (สลับ Lens, ติ๊กงานเสร็จ, กางแถบ)
///
/// ต้นแบบงดสั่นเมื่อผู้ใช้เปิดโหมดลดการเคลื่อนไหว — คนที่ตั้งค่านั้นไว้มักไวต่อ
/// สิ่งเร้า การสั่นก็นับด้วย ไม่ใช่แค่ภาพเคลื่อนไหว
///
/// อยู่ที่เดียวเพราะทุกจุดที่สั่นต้องเช็กเงื่อนไขเดียวกัน ถ้าปล่อยให้แต่ละ
/// วิดเจ็ตเขียนเอง เดี๋ยวจะมีจุดที่ลืมเช็ก
void hapticSelect(BuildContext context) {
  if (MediaQuery.disableAnimationsOf(context)) return;
  unawaited(HapticFeedback.selectionClick());
}

/// สั่นตอนเวลาที่เลือกเพิ่งชนกับนัดอื่น คู่กับกล่องเตือนที่สั่น
/// (`motionShake` ใน `docs/done-tickets/pop-bento-tickets/spec.md`)
void hapticWarn(BuildContext context) {
  if (MediaQuery.disableAnimationsOf(context)) return;
  unawaited(HapticFeedback.mediumImpact());
}

/// สั่นตอนติ๊กงานว่าเสร็จ หนักกว่า [hapticSelect] นิดหนึ่ง
/// คู่กับช่องติ๊กที่เด้ง (`motionTick` ใน `docs/done-tickets/pop-bento-tickets/spec.md`)
void hapticTick(BuildContext context) {
  if (MediaQuery.disableAnimationsOf(context)) return;
  unawaited(HapticFeedback.lightImpact());
}
