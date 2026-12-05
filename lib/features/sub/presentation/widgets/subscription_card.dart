import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/utils/thai_money_format.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:chronoshifts/features/sub/domain/billing_countdown.dart';
import 'package:chronoshifts/features/sub/domain/billing_schedule.dart';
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

  static const _minNameWidth = 110.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final color = categoryColorOf(subscription.category);
    // ชื่อบริการถูกตัดช่องว่างและบังคับไม่ว่างไว้แล้วตั้งแต่ชั้น use case
    // ตัดตามตัวที่ตาเห็น ไม่ใช่ UTF-16 ไม่งั้นอีโมจิตัวแรกจะแตกเป็นสี่เหลี่ยม
    final initial = subscription.name.characters.first.toUpperCase();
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
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 12,
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final priceStyle = text.bodyLarge!.copyWith(
                        color: cancelled ? t.ink2 : null,
                      );
                      // ชื่อบริการสำคัญกว่าการอยู่แถวเดียวกับราคา
                      // เหลือที่น้อยกว่านี้ ชื่อและหมวดหมู่จะหักกลางคำ
                      final nameRoom =
                          constraints.maxWidth -
                          60 -
                          singleLineWidth(
                            context,
                            formatBaht(subscription.price),
                            priceStyle,
                          );
                      final stacked =
                          nameRoom < scaledLength(context, _minNameWidth);
                      final identity = Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: cancelled ? t.sunk : t.surfaceOf(color),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              initial,
                              style: text.bodyLarge!.copyWith(
                                color: cancelled ? t.ink2 : t.inkOf(color),
                              ),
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
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.bodyMedium!.copyWith(
                                    color: cancelled ? t.ink2 : null,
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
                                        child: _CategoryAndCycle(
                                          category: subscription.category.label,
                                          cycle:
                                              subscription.billingCycle.label,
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
                        ],
                      );
                      final price = Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              formatBaht(subscription.price),
                              style: priceStyle,
                            ),
                          ),
                          Text(
                            subscription.billingCycle.perUnit,
                            style: text.labelSmall!.copyWith(color: t.ink2),
                          ),
                        ],
                      );
                      if (stacked) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            identity,
                            const SizedBox(height: 6),
                            price,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: identity),
                          const SizedBox(width: 8),
                          price,
                        ],
                      );
                    },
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
        ),
      ),
    );

    return Semantics(
      button: true,
      // ยกเลิกแล้วบอกด้วยสีรองและขีดฆ่า
      // ถ้าหรี่ทั้งใบตามต้นแบบ contrast จะตกเกณฑ์ ทั้งที่ยังกดแก้/สลับต่ออายุได้
      child: card,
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
      // ไม่พอวางแถวเดียวให้ปุ่มต่ออายุลงบรรทัดใหม่ทั้งปุ่ม แทนการล้นออกนอกการ์ด
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            if (cancelled)
              const _CancelledBadge()
            else if (isDaily)
              _DailyBilling(price: subscription.price)
            else
              _NextBillingInfo(
                nextBillingDate: nextBillingDateOf(subscription, today: today),
                today: today,
              ),
            _AutoRenewToggle(
              autoRenew: subscription.autoRenew,
              onTap: onToggleAutoRenew,
            ),
          ],
        ),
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

    return Container(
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
          Flexible(
            child: Text(
              SubscriptionStatus.cancelled.label,
              style: text.labelSmall!.copyWith(
                color: t.ink2,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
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

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Icon(Icons.autorenew_rounded, size: 13, color: t.ink2),
        Text(
          'ตัดทุกวัน',
          style: text.labelSmall!.copyWith(
            color: t.ink2,
            fontWeight: FontWeight.w600,
          ),
        ),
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

/// ไม่พอบรรทัดเดียวให้ขึ้นบรรทัดใหม่ตรงรอบบิล กันคำว่า "รายเดือน" แยกกัน
class _CategoryAndCycle extends StatelessWidget {
  const _CategoryAndCycle({
    required this.category,
    required this.cycle,
    required this.style,
  });

  final String category;
  final String cycle;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final line = '$category · $cycle';
        final fits =
            singleLineWidth(context, line, style) <= constraints.maxWidth;
        return Text(
          fits ? line : '$category ·\n$cycle',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: style,
        );
      },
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
/// รูปแบบเดียวกับ `TaskDoneBox` ใน `TaskCard` ของ Space — วงแขนของท่าทางจะให้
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
    final fg = autoRenew ? t.inkOf(spaceAccent) : t.ink2;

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
                  Flexible(
                    child: Text(
                      label,
                      style: text.labelSmall!.copyWith(
                        color: fg,
                        fontWeight: FontWeight.bold,
                      ),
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
