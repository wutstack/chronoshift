import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/features/sub/domain/billing_countdown.dart';
import 'package:flutter/material.dart';

/// ชิป "อีกกี่วัน" ของบริการ — เกณฑ์สีคนละชุดกับ `DateStatusChip` (ดู
/// `billingReminderLevelOf`) จึงแยกเป็นวิดเจ็ตของตัวเอง ไม่ใช้ตัวเดิม
///
/// ข้อความกำกับแสดงอยู่เสมอ ไม่สื่อสถานะด้วยสีอย่างเดียว (accessibility)
class BillingCountdownChip extends StatelessWidget {
  const BillingCountdownChip({required this.days, super.key});

  final int days;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final level = billingReminderLevelOf(days);
    final colors = switch (level) {
      BillingReminderLevel.critical => (
        bg: t.statusOverdueBg,
        fg: t.statusOverdueFg,
      ),
      BillingReminderLevel.warning => (
        bg: t.statusFutureBg,
        fg: t.statusFutureFg,
      ),
      BillingReminderLevel.normal => (bg: t.sunk, fg: t.ink2),
    };

    final label = billingCountdownLabel(days);
    final semanticLabel = switch (level) {
      BillingReminderLevel.critical => 'ถึงกำหนดเร่งด่วน $label',
      BillingReminderLevel.warning => 'ใกล้ถึงกำหนด $label',
      BillingReminderLevel.normal => label,
    };

    return Semantics(
      container: true,
      label: semanticLabel,
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: colors.bg,
            borderRadius: BorderRadius.circular(radiusStatusChip),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelSmall!.copyWith(
              color: colors.fg,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}
