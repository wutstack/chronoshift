import 'package:chronoshifts/core/domain/date_status.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/lens_entrance.dart';
import 'package:chronoshifts/features/space/domain/task_grouping.dart';
import 'package:flutter/material.dart';

/// การ์ดสรุปบนสุดของ Space: วันนี้ คืบหน้าไปแค่ไหน และมีอะไรต้องรีบ
///
/// เลื่อนหายไปกับรายการ พื้นที่จอจึงกลับไปเป็นของงานทันทีที่ผู้ใช้เริ่มไล่ดู
/// พื้นทึบสี Space ตัวอักษรเกือบดำ แบบเดียวกับกล่อง "งานวันนี้" บน Today
/// พื้นอ่อนแบบเดิมกลืนกับพื้นหลังของจอในธีมสว่าง
class SpaceOverviewCard extends StatelessWidget {
  const SpaceOverviewCard({
    required this.summary,
    required this.today,
    super.key,
  });

  final TaskSummary summary;
  final DateTime today;

  String get _headline => summary.remaining > 0
      ? 'เหลืออีก ${summary.remaining} งาน'
      : 'เคลียร์งานหมดแล้ว';

  String get _subline => summary.remaining > 0
      ? 'ทำไปแล้ว ${summary.done} จาก ${summary.total} งาน'
      : 'ทำครบทั้ง ${summary.total} งาน';

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final ink = t.inkOnAccent;
    final percent = (summary.progress * 100).round();
    final date = '${thaiWeekday(today)} ${thaiDay(today)}';
    // ทุกครั้งที่เข้า Space วงเติมจากศูนย์พร้อมตัวเลขที่นับขึ้น
    final count = LensEntrance.countOf(context) ?? kAlwaysCompleteAnimation;

    return Semantics(
      container: true,
      label:
          '$date $_headline $_subline '
          '${DateStatus.overdue.label} ${summary.overdue} '
          '${DateStatus.active.label} ${summary.active} '
          '${DateStatus.future.label} ${summary.upcoming}',
      child: ExcludeSemantics(
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: spaceAccent.hex,
            borderRadius: BorderRadius.circular(radiusTile),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  SizedBox.square(
                    dimension: 56,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox.square(
                          dimension: 56,
                          // วงเติมตามงานที่ติ๊กด้วยจังหวะเดียวกับตัวเลข
                          // ที่นับขึ้นใน bento ของ Today
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(end: summary.progress),
                            duration: context.motion(motionCount),
                            curve: curveCount,
                            builder: (context, value, _) => AnimatedBuilder(
                              animation: count,
                              builder: (context, _) =>
                                  CircularProgressIndicator(
                                    value: value * count.value,
                                    strokeWidth: 6,
                                    strokeCap: StrokeCap.round,
                                    color: ink,
                                    // รางจางของสีเดียวกัน วงที่ 0% ยังเห็น
                                    // ว่าเป็นวง
                                    backgroundColor: ink.withValues(
                                      alpha: 0.16,
                                    ),
                                  ),
                            ),
                          ),
                        ),
                        // ช่องในวงกว้างคงที่ "100%" จะแยกเป็นสองบรรทัด
                        SizedBox(
                          width: 42,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: CountUpText(
                              '$percent%',
                              style: text.labelMedium!.copyWith(color: ink),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          date,
                          style: text.bodySmall!.copyWith(
                            color: t.inkOnAccent2,
                          ),
                        ),
                        const SizedBox(height: 1),
                        CountUpText(
                          _headline,
                          style: text.titleMedium!.copyWith(color: ink),
                        ),
                        CountUpText(
                          _subline,
                          style: text.bodySmall!.copyWith(
                            color: t.inkOnAccent2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Stat(
                      status: DateStatus.overdue,
                      count: summary.overdue,
                    ),
                    const SizedBox(width: 8),
                    _Stat(status: DateStatus.active, count: summary.active),
                    const SizedBox(width: 8),
                    _Stat(status: DateStatus.future, count: summary.upcoming),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.status, required this.count});

  final DateStatus status;
  final int count;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: BorderRadius.circular(radiusInput),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CountUpText(
              '$count',
              style: text.titleMedium!.copyWith(
                // เลขศูนย์ไม่ใช่เรื่องที่ต้องรีบ ไม่ต้องใส่สีแย่งความสนใจ
                color: count == 0
                    ? t.ink2
                    : t.statusChipColors(status).foreground,
              ),
            ),
            // ถ้าขึ้นบรรทัดใหม่ การ์ดสามใบจะสูงไม่เท่ากันและหักกลางคำ
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                status.label,
                style: text.labelSmall!.copyWith(color: t.ink2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
