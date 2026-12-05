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
          // ยอดเงินคือสิ่งที่มาดูหน้านี้ ห้ามถูกตัดเป็น "฿1,2…" ตอนที่ไม่พอที่
          // ให้ป้ายจำนวนรายการขึ้นบรรทัดใหม่แทน
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 8,
            children: [
              // ตัวเลขหักกลางจำนวนอ่านผิดได้ ไม่พอให้ย่อทั้งก้อน
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  formatBaht(summary.chargedThisMonth),
                  style: text.headlineMedium!.copyWith(color: accentInk),
                ),
              ),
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
          for (final (index, row) in _rows(summary).indexed) ...[
            if (index > 0) const SizedBox(height: 7),
            _SummaryRow(label: row.label, value: row.value, color: accentInk),
          ],
          if (upcoming != null) ...[
            const SizedBox(height: 7),
            // จอแคบหรือตัวอักษรใหญ่ ข้อความสองป้ายจะเบียดชื่อบริการจนล้น
            // จึงให้ขึ้นบรรทัดใหม่ได้แทนการบังคับอยู่แถวเดียว
            Wrap(
              spacing: 6,
              runSpacing: 2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(Icons.schedule_outlined, size: 16, color: accentInk),
                Text(
                  'ตัดเงินถัดไป',
                  style: text.bodySmall!.copyWith(color: accentInk),
                ),
                Text(
                  upcoming.subscription.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall!.copyWith(
                    color: accentInk,
                    fontWeight: FontWeight.bold,
                  ),
                ),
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

/// แถวยอดระยะยาว — รอบบิลที่ไม่มียอดไม่ต้องขึ้น ยกเว้นรายจ่ายต่อปีที่เป็น
/// ยอดรวม ขึ้นศูนย์ได้ (เจ้าของงานขอ 2026-12-05)
List<({String label, String value})> _rows(SubscriptionSummary summary) => [
  if (summary.averageDaily > 0)
    (
      label: 'เฉลี่ยต่อวัน (รายวัน)',
      value: '${formatBaht(summary.averageDaily)}/วัน',
    ),
  if (summary.averageMonthly > 0)
    (
      label: 'เฉลี่ยต่อเดือน (รายเดือน)',
      value: '${formatBaht(summary.averageMonthly)}/เดือน',
    ),
  if (summary.averageYearly > 0)
    (
      label: 'เฉลี่ยต่อปี (รายปี)',
      value: '${formatBaht(summary.averageYearly)}/ปี',
    ),
  (label: 'รายจ่ายต่อปี', value: '${formatBaht(summary.yearlyTotal)}/ปี'),
];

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

    // ยอดเงินยาวกว่าที่เหลือให้ขึ้นบรรทัดใหม่ทั้งก้อน ถ้าใช้ Row ป้ายจะถูกบีบจน
    // เหลือตัวอักษรละบรรทัด
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: 8,
      children: [
        // ค่อนข้างยาว ขึ้นสองบรรทัดจะแยกคำในวงเล็บออกจากกัน
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: text.bodySmall!.copyWith(color: color),
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: text.bodySmall!.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
