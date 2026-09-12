import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/utils/thai_money_format.dart';
import 'package:chronoshifts/features/sub/domain/billing_countdown.dart';
import 'package:chronoshifts/features/sub/domain/subscription_summary.dart';
import 'package:flutter/material.dart';

/// การ์ดสรุปยอดตัดเงินจริงของ Lens Sub ตาม Ticket 12
class SubscriptionSummaryCard extends StatelessWidget {
  const SubscriptionSummaryCard({
    required this.summary,
    required this.today,
    super.key,
  });

  final SubscriptionSummary summary;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final accentInk = t.subSummaryInk;
    final upcoming = summary.upcoming;

    return Container(
      margin: const EdgeInsets.only(bottom: 22),
      padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 15),
      decoration: BoxDecoration(
        color: t.surfaceOf(subAccent),
        border: Border.all(color: t.line),
        borderRadius: BorderRadius.circular(radiusCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'ตัดเงินจริงในเดือน${thaiMonth(today)}',
            style: text.labelSmall!.copyWith(
              color: accentInk,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 5),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  formatBaht(summary.chargedThisMonth),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.headlineMedium!.copyWith(color: accentInk),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${summary.chargedItemCount} รายการเดือนนี้',
                style: text.bodySmall!.copyWith(
                  color: accentInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Divider(height: 1, color: t.line),
          const SizedBox(height: 11),
          _SummaryRow(
            label: 'เฉลี่ยต่อเดือน (รวมรายปี)',
            value: '${formatBaht(summary.averageMonthly)}/เดือน',
            color: accentInk,
          ),
          if (upcoming != null) ...[
            const SizedBox(height: 7),
            Row(
              children: [
                Icon(Icons.schedule_outlined, size: 16, color: accentInk),
                const SizedBox(width: 6),
                Text(
                  'ตัดเงินถัดไป',
                  style: text.bodySmall!.copyWith(color: accentInk),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    upcoming.subscription.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: text.bodySmall!.copyWith(
                      color: accentInk,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '· ${billingCountdownLabel(upcoming.days)}',
                  style: text.bodySmall!.copyWith(
                    color: accentInk,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: text.bodySmall!.copyWith(color: color),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: text.bodySmall!.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
