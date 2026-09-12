import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/utils/thai_money_format.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/features/sub/domain/billing_countdown.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/presentation/sub_category_style.dart';
import 'package:flutter/material.dart';

/// การ์ดบริการหนึ่งใบในรายการของ Lens Sub
///
/// แถวบนบอกชื่อ/หมวดหมู่/ราคา (ticket 10) แถวล่างบอกรอบบิลกับปุ่มสลับ
/// ต่ออายุอัตโนมัติ (ticket 11)
class SubscriptionCard extends StatelessWidget {
  const SubscriptionCard({
    required this.subscription,
    required this.onTap,
    required this.onToggleAutoRenew,
    required this.today,
    super.key,
  });

  final Subscription subscription;
  final VoidCallback onTap;
  final VoidCallback onToggleAutoRenew;

  /// "วันนี้" ที่หน้าจออ่านมาให้ — การ์ดห้ามอ่านนาฬิกาเอง เหมือน `TaskCard`
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final color = categoryColorOf(subscription.category);
    // ชื่อบริการถูกตัดช่องว่างและบังคับไม่ว่างไว้แล้วตั้งแต่ชั้น use case
    final initial = subscription.name[0].toUpperCase();
    final cancelled = subscription.status == SubscriptionStatus.cancelled;

    final card = Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: t.surface,
        border: Border.all(color: t.line),
        borderRadius: BorderRadius.circular(radiusCard),
        boxShadow: cancelled ? null : t.shadowCard,
      ),
      // clip อยู่ที่ ClipRRect ชั้นในเท่านั้น ไม่ใช่ clipBehavior ของ Container
      // ตัวนี้เอง — ถ้า clip พร้อมกับ boxShadow บน decoration เดียวกัน Flutter
      // จะตัดเงาทิ้งไปด้วย เพราะ clip ห่อรอบกล่องที่วาดเงาแล้วอีกที
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radiusCard),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: t.surfaceOf(color),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      initial,
                      style: text.bodyLarge!.copyWith(color: t.inkOf(color)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          subscription.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyMedium!.copyWith(
                            decoration: cancelled
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: color.hex,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  '${subscription.category.label} · '
                                  '${subscription.billingCycle.label}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.labelMedium!.copyWith(
                                    color: t.ink2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        formatBaht(subscription.price),
                        style: text.bodyLarge,
                      ),
                      Text(
                        subscription.billingCycle.perUnit,
                        style: text.labelSmall!.copyWith(color: t.ink3),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            _BillingMetaRow(
              subscription: subscription,
              today: today,
              cancelled: cancelled,
              onToggleAutoRenew: onToggleAutoRenew,
            ),
          ],
        ),
      ),
    );

    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        // ยกเลิกแล้วหรี่ทั้งใบตามต้นแบบ แต่ยังกดเข้าไปแก้/สลับต่ออายุได้อยู่
        child: cancelled ? Opacity(opacity: 0.66, child: card) : card,
      ),
    );
  }
}

/// แถวล่างของการ์ด — รอบบิล/ยอดประมาณต่อเดือน/ป้ายยกเลิก คู่กับปุ่มสลับ
/// ต่ออายุอัตโนมัติที่กดได้เสมอไม่ว่าบริการจะอยู่สถานะไหน (ตาม `SubCard` ใน
/// ต้นแบบที่วางปุ่มนี้ไว้นอกเงื่อนไขของเนื้อหาฝั่งซ้าย)
class _BillingMetaRow extends StatelessWidget {
  const _BillingMetaRow({
    required this.subscription,
    required this.today,
    required this.cancelled,
    required this.onToggleAutoRenew,
  });

  final Subscription subscription;
  final DateTime today;
  final bool cancelled;
  final VoidCallback onToggleAutoRenew;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final isDaily = subscription.billingCycle == BillingCycle.daily;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        color: cancelled ? Colors.transparent : t.inset,
        border: Border(top: BorderSide(color: t.lineSoft)),
      ),
      child: Row(
        children: [
          Expanded(
            child: cancelled
                ? const _CancelledBadge()
                : isDaily
                ? _DailyBilling(price: subscription.price)
                : _NextBillingInfo(
                    nextBillingDate: subscription.nextBillingDate,
                    today: today,
                  ),
          ),
          const SizedBox(width: 8),
          _AutoRenewToggle(
            autoRenew: subscription.autoRenew,
            onTap: onToggleAutoRenew,
          ),
        ],
      ),
    );
  }
}

/// ป้าย "ยกเลิกแล้ว" แทนที่แถวรอบบิลเมื่อบริการถูกยกเลิก
class _CancelledBadge extends StatelessWidget {
  const _CancelledBadge();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: t.sunk,
            borderRadius: BorderRadius.circular(radiusStatusChip),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cancel_outlined, size: 12, color: t.ink2),
              const SizedBox(width: 5),
              Text(
                SubscriptionStatus.cancelled.label,
                style: text.labelSmall!.copyWith(
                  color: t.ink2,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// บริการรายวัน — "ตัดทุกวัน" ไม่มีวันตัดเงินให้นับ จึงโชว์ยอดประมาณต่อเดือน
/// (ราคา × 30) แทนวันตัดเงินกับชิปนับวัน ตามข้อกำหนดของ ticket 11
class _DailyBilling extends StatelessWidget {
  const _DailyBilling({required this.price});

  final double price;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.autorenew_rounded, size: 13, color: t.ink2),
        const SizedBox(width: 5),
        Text(
          'ตัดทุกวัน',
          style: text.labelSmall!.copyWith(
            color: t.ink2,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: t.surfaceOf(subAccent),
            borderRadius: BorderRadius.circular(radiusStatusChip),
          ),
          child: Text(
            '~${formatBaht(price * 30)}/เดือน',
            style: text.labelSmall!.copyWith(
              color: t.inkOf(subAccent),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}

/// บริการรายเดือน/รายปี — วันตัดเงินรอบถัดไปคู่กับชิปนับวัน
class _NextBillingInfo extends StatelessWidget {
  const _NextBillingInfo({required this.nextBillingDate, required this.today});

  final DateTime nextBillingDate;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final days = daysUntilNextBilling(nextBillingDate, today: today);

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Icon(Icons.calendar_today_outlined, size: 13, color: t.ink2),
        Text(
          thaiDay(nextBillingDate),
          style: text.labelSmall!.copyWith(
            color: t.ink2,
            fontWeight: FontWeight.w600,
          ),
        ),
        BillingCountdownChip(days: days),
      ],
    );
  }
}

/// ชิป "อีกกี่วัน" ของ Lens Sub — เกณฑ์สีคนละชุดกับ `DateStatusChip` (ดู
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

/// ปุ่มสลับต่ออายุอัตโนมัติ — กดจากการ์ดได้เลยโดยไม่ต้องเปิดฟอร์ม
///
/// เป็น `GestureDetector` แยกซ้อนอยู่ในการ์ดที่ก็แตะแล้วเปิดฟอร์มได้เหมือนกัน
/// รูปแบบเดียวกับ `_DoneBox` ใน `TaskCard` ของ Space — วงแขนของท่าทางจะให้
/// ตัวที่อยู่ในสุดกินคลิกไปเอง ไม่ต้องหยุดการลามของอีเวนต์เอง
class _AutoRenewToggle extends StatelessWidget {
  const _AutoRenewToggle({required this.autoRenew, required this.onTap});

  final bool autoRenew;
  final VoidCallback onTap;

  void _tap(BuildContext context) {
    hapticSelect(context);
    onTap();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final label = autoRenew ? 'ต่ออัตโนมัติ' : 'ปิดต่ออายุ';
    // เขียวของ Lens Space ไม่ใช่ม่วงของ Sub — ต้นแบบ (`sub.jsx:141`) จงใจใช้
    // `SPACE.deep/soft` ตรงนี้ให้เขียวสื่อว่า "เปิดอยู่" ไม่ได้สื่อว่าเป็น Lens
    // ไหน ถ้าเปลี่ยนเป็น subAccent ปุ่มจะกลืนไปกับสีประจำหน้าจนดูไม่ออกว่าเปิด
    final fg = autoRenew ? t.inkOf(spaceAccent) : t.ink3;

    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: () => _tap(context),
        child: MinTapTarget(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: autoRenew ? t.surfaceOf(spaceAccent) : t.sunk,
              borderRadius: BorderRadius.circular(radiusStatusChip),
            ),
            child: ExcludeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.autorenew_rounded, size: 12, color: fg),
                  const SizedBox(width: 4),
                  Text(
                    label,
                    style: text.labelSmall!.copyWith(
                      color: fg,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
