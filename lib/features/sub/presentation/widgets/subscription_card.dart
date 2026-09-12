import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/thai_money_format.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/presentation/sub_category_style.dart';
import 'package:flutter/material.dart';

/// การ์ดบริการหนึ่งใบในรายการของ Lens Sub
///
/// แถวบนเท่านั้นตามขอบเขตของ ticket 10 — แถวล่างที่บอกวันตัดเงินรอบถัดไป
/// กับปุ่มสลับต่ออายุอัตโนมัติมาใน ticket 11
class SubscriptionCard extends StatelessWidget {
  const SubscriptionCard({
    required this.subscription,
    required this.onTap,
    super.key,
  });

  final Subscription subscription;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final color = categoryColorOf(subscription.category);
    // ชื่อบริการถูกตัดช่องว่างและบังคับไม่ว่างไว้แล้วตั้งแต่ชั้น use case
    final initial = subscription.name[0].toUpperCase();

    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          decoration: BoxDecoration(
            color: t.surface,
            border: Border.all(color: t.line),
            borderRadius: BorderRadius.circular(radiusCard),
            boxShadow: t.shadowCard,
          ),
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
                      style: text.bodyMedium,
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
      ),
    );
  }
}
