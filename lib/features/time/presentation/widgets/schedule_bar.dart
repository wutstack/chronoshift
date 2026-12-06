import 'dart:math' as math;

import 'package:chronoshifts/core/domain/day_time.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/dashed_border.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/time/domain/conflict.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:flutter/material.dart';

/// นัดอื่นของวันที่กำลังเลือก ใช้ทั้งในฟอร์มนัดและตัวเลือกเวลา
///
/// [others] ไม่รวมนัดที่กำลังแก้อยู่ ฟอร์มจึงไม่เตือนว่าชนกับตัวเอง
class DayEvents {
  const DayEvents({
    required this.date,
    required this.others,
    required this.projects,
  });

  final DateTime date;
  final List<Event> others;
  final List<Project> projects;

  /// นัดแรกที่ช่วงไม่ว่าง [busy] ทับ (กติกาเดียวกับตอนบันทึก)
  Event? conflictWith(BusySpan busy) =>
      findConflict(date: date, busy: busy, excludeId: null, others: others);

  /// สีที่ใช้วาดนัด: สีโปรเจกต์ หรือสีของกล่องเข้า
  PaletteColor colorOf(Event event) {
    for (final project in projects) {
      if (project.id == event.projectId) return paletteColorOf(project.color);
    }
    return inboxColor;
  }
}

/// นัดหนึ่งช่วงบนแถบตาราง
///
/// `busy` รวมเวลาเดินทางแล้ว ส่วนตั้งแต่ `busy.from` ถึง `start` คือเวลา
/// เดินทาง วาดเป็นเส้นประ
typedef ScheduleBlock = ({
  BusySpan busy,
  Duration start,
  PaletteColor color,
  String? label,
});

/// แถบเวลาเล็ก ๆ ของวัน แถวบนเป็นนัดอื่น แถวล่างเป็นนัดที่กำลังตั้ง
/// ช่วงที่ทับกันเป็นสีนัดชนเต็มความสูง
///
/// เป็นภาพประกอบ ข้อความที่วางคู่กันต้องบอกเรื่องนัดชนครบเอง screen reader
/// จึงข้ามแถบนี้
class ScheduleBar extends StatelessWidget {
  const ScheduleBar({
    required this.window,
    required this.others,
    required this.current,
    this.filled = true,
    super.key,
  });

  final BusySpan window;
  final List<ScheduleBlock> others;
  final ScheduleBlock current;

  /// มีพื้นรางไหม ในกล่องเตือนนัดชนไม่มี พื้นกล่องเป็นสีเตือนอยู่แล้ว
  final bool filled;

  static const _gap = 4.0;
  static const _radius = 5.0;
  static const _minBlock = 3.0;
  static const _maxTextScale = 1.3;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: _maxTextScale,
        child: Builder(builder: _build),
      ),
    );
  }

  Widget _build(BuildContext context) {
    final t = context.tokens;
    final labelStyle = Theme.of(context).textTheme.labelSmall!;
    final scaler = MediaQuery.textScalerOf(context);
    final rowHeight = math
        .max(18, scaler.scale(labelStyle.fontSize!) * 1.3 + 4)
        .toDouble();
    final trackHeight = rowHeight * 2 + _gap * 3;
    final minutes = (window.to - window.from).inMinutes;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        double x(Duration time) =>
            ((time - window.from).inMinutes / minutes).clamp(0.0, 1.0) * width;

        List<Widget> block(ScheduleBlock block, double top) {
          final fill = block.color.hex;
          // สีสดบางสีแทบหายบนพื้นสว่าง ธีมสว่างจึงมีขอบเหมือนวงสีโปรเจกต์
          final edge = t.swatchBorderOf(block.color);
          final travelLeft = x(block.busy.from);
          final left = x(block.start);
          final right = math.max(x(block.busy.to), left + _minBlock);
          final label = block.label;
          return [
            if (left > travelLeft)
              Positioned(
                left: travelLeft,
                width: left - travelLeft,
                top: top,
                height: rowHeight,
                child: DashedBorder(
                  color: edge ?? fill,
                  radius: _radius,
                  child: const SizedBox.expand(),
                ),
              ),
            Positioned(
              left: left,
              width: right - left,
              top: top,
              height: rowHeight,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: fill,
                  border: edge == null ? null : Border.all(color: edge),
                  borderRadius: BorderRadius.circular(_radius),
                ),
                child: label == null
                    ? null
                    : Text(
                        label,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.clip,
                        style: labelStyle.copyWith(color: t.inkOnFill(fill)),
                      ),
              ),
            ),
          ];
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: trackHeight,
              child: Stack(
                children: [
                  if (filled)
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: t.bg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  for (final other in others)
                    if (overlapOf(current.busy, other.busy) case final overlap?)
                      Positioned(
                        left: x(overlap.from),
                        width: x(overlap.to) - x(overlap.from),
                        top: 0,
                        bottom: 0,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: t.conflictBand,
                            border: Border.symmetric(
                              vertical: BorderSide(
                                color: t.statusOverdueFg,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                  for (final other in others) ...block(other, _gap),
                  ...block(current, _gap * 2 + rowHeight),
                ],
              ),
            ),
            const SizedBox(height: _gap),
            _HourLabels(
              window: window,
              style: labelStyle.copyWith(color: t.ink2),
            ),
          ],
        );
      },
    );
  }
}

/// ป้ายชั่วโมงใต้แถบ ไม่เกินห้าป้าย ป้ายแรกชิดซ้าย ป้ายสุดท้ายชิดขวา
class _HourLabels extends StatelessWidget {
  const _HourLabels({required this.window, required this.style});

  final BusySpan window;
  final TextStyle style;

  static const _maxLabels = 5;

  /// ขอบท้ายของวันเป็น 24:00 ไม่ใช่ 00:00 ที่ `formatDayTime` วนกลับ
  static String _label(Duration time) =>
      time == const Duration(hours: 24) ? '24:00' : formatDayTime(time);

  @override
  Widget build(BuildContext context) {
    final hours = (window.to - window.from).inHours;
    final step = math.max(1, (hours / (_maxLabels - 1)).ceil());
    final total = (window.to - window.from).inMinutes;
    // แถวสูงเท่าป้ายหนึ่งบรรทัด ป้ายจริงวางทับตามตำแหน่งของชั่วโมง
    final painter = TextPainter(
      text: TextSpan(text: '00:00', style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final height = painter.height;
    painter.dispose();

    return SizedBox(
      height: height,
      child: Stack(
        children: [
          for (var hour = 0; hour <= hours; hour += step)
            Positioned.fill(
              child: Align(
                alignment: Alignment(
                  -1 + 2 * (Duration(hours: hour).inMinutes / total),
                  0,
                ),
                child: Text(
                  _label(window.from + Duration(hours: hour)),
                  style: style,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
