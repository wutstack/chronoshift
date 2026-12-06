import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_money_format.dart';
import 'package:chronoshifts/core/widgets/dashed_border.dart';
import 'package:chronoshifts/core/widgets/dot_separated_text.dart';
import 'package:chronoshifts/core/widgets/lens_entrance.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/service_icon_tile.dart';
import 'package:flutter/material.dart';

/// การ์ดบริการหนึ่งใบในหน้า Sub: ไอคอน ชื่อ "หมวด · รอบบิล · ต่ออายุ" และราคา
///
/// แตะทั้งใบแล้วเปิดฟอร์มแก้ไข การสลับต่ออายุอัตโนมัติอยู่ในฟอร์ม
/// (pop-bento ticket 09) วันตัดเงินอยู่บนหัววันของหมวด "ตัดเงินถัดไป"
/// ไม่ได้อยู่บนการ์ด บริการที่ยกเลิกแล้วเป็นการ์ดเส้นประ ราคาขีดฆ่า
class SubscriptionCard extends StatelessWidget {
  const SubscriptionCard({
    required this.subscription,
    required this.onTap,
    this.highlighted = false,
    super.key,
  });

  final Subscription subscription;
  final VoidCallback onTap;

  /// การ์ดในกลุ่ม "วันนี้" — ขอบสี Sub ให้เด่นกว่ากลุ่มอื่น
  final bool highlighted;

  /// ไอคอนของบริการ
  static const double iconSize = ServiceIconTile.card;
  static const _gap = 12.0;
  static const _padding = EdgeInsets.fromLTRB(14, 12, 14, 12);

  /// ชื่อแคบกว่านี้ (ที่ตัวอักษรปกติ) ให้ราคาลงไปอยู่ใต้ชื่อ ไม่งั้นชื่อและ
  /// หมวดหมู่จะหักกลางคำ — เกณฑ์เดียวกับแถวบริการในปฏิทินของ Time
  static const _minNameWidth = 110.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final cancelled = subscription.status == SubscriptionStatus.cancelled;
    final priceText = formatBaht(subscription.price);
    final priceStyle = text.titleSmall!.copyWith(
      color: cancelled ? t.ink3 : null,
      decoration: cancelled ? TextDecoration.lineThrough : null,
      decorationColor: cancelled ? t.ink3 : null,
    );

    final content = Padding(
      padding: _padding,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked =
              constraints.maxWidth -
                  iconSize -
                  _gap * 2 -
                  singleLineWidth(context, priceText, priceStyle) <
              scaledLength(context, _minNameWidth);
          final price = CountUpText(
            priceText,
            maxLines: 1,
            style: priceStyle,
          );

          return Row(
            children: [
              ServiceIconTile.of(subscription, size: iconSize),
              const SizedBox(width: _gap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subscription.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyLarge!.copyWith(
                        fontWeight: FontWeight.w600,
                        color: cancelled ? t.ink2 : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    DotSeparatedText(
                      [
                        subscription.category.label,
                        subscription.billingCycle.label,
                        if (!cancelled) _renewalLabel(subscription.autoRenew),
                      ],
                      style: text.bodySmall!.copyWith(
                        color: cancelled ? t.ink3 : t.ink2,
                      ),
                    ),
                    if (stacked) ...[
                      const SizedBox(height: 4),
                      // ราคายาวกว่าทั้งช่องย่อทั้งก้อน ไม่หักกลางตัวเลข
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: price,
                      ),
                    ],
                  ],
                ),
              ),
              if (!stacked) ...[const SizedBox(width: _gap), price],
            ],
          );
        },
      ),
    );

    final shape = BorderRadius.circular(radiusCard);
    final tappable = Semantics(
      // โหนดของตัวเอง การ์ดใบเดียวใต้หัววันจะได้ไม่ไปรวมกับหัววัน
      container: true,
      button: true,
      child: InkWell(
        onTap: () {
          hapticSelect(context);
          onTap();
        },
        borderRadius: shape,
        child: content,
      ),
    );

    if (cancelled) {
      return DashedBorder(
        color: t.line,
        radius: radiusCard,
        child: Material(
          type: MaterialType.transparency,
          borderRadius: shape,
          clipBehavior: Clip.antiAlias,
          child: tappable,
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: shape, boxShadow: t.shadowCard),
      child: Material(
        color: t.surface,
        shape: RoundedRectangleBorder(
          borderRadius: shape,
          side: highlighted
              ? BorderSide(color: t.accentInk(subAccent), width: 1.5)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: tappable,
      ),
    );
  }
}

/// คำของ Auto-renew ตาม `CONTEXT.md`
String _renewalLabel(bool autoRenew) =>
    autoRenew ? 'ต่ออัตโนมัติ' : 'ปิดต่ออายุ';
