import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/utils/thai_money_format.dart';
import 'package:chronoshifts/core/widgets/lens_entrance.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:chronoshifts/features/sub/domain/subscription_summary.dart';
import 'package:flutter/material.dart';

/// การ์ดสรุปบนสุดของ Sub: ยอดตัดเงินจริงของเดือนนี้ตัวใหญ่ และกล่องตัวเลข
/// ระยะยาว
///
/// พื้นทึบสี Sub ตัวอักษรเกือบดำ แบบกล่องใกล้ตัดเงินบน Today กล่องตัวเลข
/// เป็นพื้นเกือบดำ ตัวเลขทุกตัวมาจาก [SubscriptionSummary] ไม่คำนวณเอง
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
    final ink = t.inkOnAccent;
    final month = 'ตัดเงินจริงในเดือน${thaiMonthName(today)}';
    final amount = formatBaht(summary.chargedThisMonth);
    final count = '${summary.chargedItemCount} รายการเดือนนี้';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: subAccent.hex,
        borderRadius: BorderRadius.circular(radiusTile),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            label: '$month $amount $count',
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(month, style: text.labelLarge!.copyWith(color: ink)),
                const SizedBox(height: 2),
                // ยอดเงินคือสิ่งที่มาดูหน้านี้ ตัวเลขหักกลางจำนวนอ่านผิดได้
                // ไม่พอให้ย่อทั้งก้อน
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: CountUpText(
                    amount,
                    style: text.displayMedium!.copyWith(color: ink),
                  ),
                ),
                const SizedBox(height: 2),
                CountUpText(
                  count,
                  style: text.bodyMedium!.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _AverageBoxes(rows: _averageRowsOf(summary)),
        ],
      ),
    );
  }
}

/// กล่องตัวเลขหนึ่งกล่อง — บนจอเป็นคำสั้น screen reader อ่านคำเต็มเดิม
typedef _AverageRow = ({String short, String full, String value, String unit});

/// กล่องตัวเลขระยะยาวตามกติกา "ตัวเลขระยะยาวบนการ์ดสรุป Sub" ของ spec-v1
///
/// รอบบิลที่ไม่มียอดไม่ต้องขึ้น ยกเว้นรายจ่ายต่อปีที่เป็นยอดรวม ขึ้นศูนย์ได้
/// (เจ้าของงานขอ 2026-12-05) เรียงจากรอบสั้นไปยาวแล้วปิดท้ายด้วยยอดรวม
/// แต่ละรอบบิลแยกยอดของตัวเอง ไม่เกลี่ยข้ามรอบ
List<_AverageRow> _averageRowsOf(SubscriptionSummary summary) => [
  if (summary.averageDaily > 0)
    (
      short: 'รายวันรวม',
      full: 'เฉลี่ยต่อวัน (รายวัน)',
      value: formatBaht(summary.averageDaily),
      unit: '/วัน',
    ),
  if (summary.averageMonthly > 0)
    (
      short: 'รายเดือนรวม',
      full: 'เฉลี่ยต่อเดือน (รายเดือน)',
      value: formatBaht(summary.averageMonthly),
      unit: '/เดือน',
    ),
  if (summary.averageYearly > 0)
    (
      short: 'รายปีรวม',
      full: 'เฉลี่ยต่อปี (รายปี)',
      value: formatBaht(summary.averageYearly),
      unit: '/ปี',
    ),
  (
    short: 'รายจ่ายต่อปี',
    full: 'รายจ่ายต่อปี',
    value: formatBaht(summary.yearlyTotal),
    unit: '/ปี',
  ),
];

/// กล่องเรียงเป็นแถว กว้างเท่ากันทุกกล่อง
///
/// วางได้มากสุดสามกล่องต่อแถว สี่กล่องเป็นสองแถวแถวละสอง ถ้าคำในกล่อง
/// ไม่พอบรรทัดเดียว (จอแคบหรือตัวอักษรใหญ่) ลดจำนวนกล่องต่อแถวลง
/// ไม่ปล่อยให้คำหักกลางคำ
class _AverageBoxes extends StatelessWidget {
  const _AverageBoxes({required this.rows});

  final List<_AverageRow> rows;

  static const _gap = 8.0;
  static const _padding = EdgeInsets.symmetric(horizontal: 12, vertical: 10);

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final labelStyle = text.bodySmall!.copyWith(color: t.inkBoxInk2);
    final valueStyle = text.titleSmall!.copyWith(color: t.inkBoxInk);
    final unitStyle = text.labelSmall!.copyWith(color: t.inkBoxInk2);

    return LayoutBuilder(
      builder: (context, constraints) {
        // นับระยะขอบในของกล่องด้วย ไม่งั้นวัดว่าพอแต่วาดจริงหักคำ
        // (docs/troubleshooting/fit-check-ignores-border.md)
        final needed =
            rows
                .expand(
                  (row) => [
                    singleLineWidth(context, row.short, labelStyle),
                    singleLineWidth(context, row.value, valueStyle),
                    singleLineWidth(context, row.unit, unitStyle),
                  ],
                )
                .reduce((a, b) => a > b ? a : b) +
            _padding.horizontal;
        final options = rows.length == 4
            ? const [2, 1]
            : [for (var c = rows.length; c >= 1; c--) c];
        final columns = options.firstWhere(
          (c) => (constraints.maxWidth - _gap * (c - 1)) / c >= needed,
          orElse: () => 1,
        );

        Widget box(_AverageRow row) => Semantics(
          container: true,
          label: '${row.full} ${row.value}${row.unit}',
          excludeSemantics: true,
          child: Container(
            padding: _padding,
            decoration: BoxDecoration(
              color: t.inkBox,
              borderRadius: BorderRadius.circular(radiusInput),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(row.short, style: labelStyle),
                // ยอดยาวกว่ากล่องย่อทั้งก้อน ไม่หักกลางตัวเลข
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: CountUpText(row.value, style: valueStyle),
                ),
                Text(row.unit, style: unitStyle),
              ],
            ),
          ),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var start = 0; start < rows.length; start += columns) ...[
              if (start > 0) const SizedBox(height: _gap),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < columns; i++) ...[
                      if (i > 0) const SizedBox(width: _gap),
                      Expanded(
                        child: start + i < rows.length
                            ? box(rows[start + i])
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
