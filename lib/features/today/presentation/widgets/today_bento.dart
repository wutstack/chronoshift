import 'dart:math' as math;

import 'package:chronoshifts/core/domain/day_time.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_money_format.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:chronoshifts/features/today/domain/today_digest.dart';
import 'package:flutter/material.dart';

/// กล่องตัวเลขใต้หัวข้อของ Today — งานวันนี้ นัดหมาย และใกล้ตัดเงิน
///
/// ตัวเลขทุกตัวมาจาก [TodayDigest] แตะกล่องแล้วไปที่เดียวกับหัวหมวดของมัน
/// แต่ละกล่องอ่านออกเสียงเป็นประโยคเดียว ไม่ใช่ตัวเลขลอย ๆ ตามด้วยป้าย
///
/// สองคอลัมน์เมื่อตัวเลขและป้ายของทุกกล่องพออยู่บรรทัดเดียวในครึ่งความกว้าง
/// ไม่พอให้เรียงเป็นคอลัมน์เดียว เพราะคำไทยในช่องแคบจะหักกลางคำ
class TodayBento extends StatelessWidget {
  const TodayBento({
    required this.digest,
    required this.showCharges,
    required this.count,
    required this.onOpenTasks,
    required this.onOpenEvents,
    required this.onOpenCharges,
    super.key,
  });

  final TodayDigest digest;

  /// ซ่อน Sub แล้วไม่มีกล่องใกล้ตัดเงิน
  final bool showCharges;

  /// 0 → 1 ตัวเลขนับขึ้นจากศูนย์ถึงค่าจริง (`motionCount`)
  final Animation<double> count;

  final VoidCallback onOpenTasks;
  final VoidCallback onOpenEvents;
  final VoidCallback onOpenCharges;

  static const _gap = 10.0;

  /// กล่องงานวันนี้สูงสองแถว ตามดีไซน์
  static const _tallTileHeight = 210.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final next = digest.nextEvent;
    final overdue = digest.overdueTaskCount;
    final taskTotal = digest.tasks.total;
    final eventTotal = digest.events.length;
    final nextLabel = next == null
        ? null
        : next.ongoing
        ? 'กำลังเกิดขึ้น'
        : formatDayTime(next.item.event.start);

    final tasks = _TileSpec(
      fill: spaceAccent.hex,
      ink: t.inkOnAccent,
      label: 'งานวันนี้',
      value: (progress) => '${(taskTotal * progress).round()}',
      finalValue: '$taskTotal',
      big: true,
      badge: overdue > 0 ? 'เลยกำหนด $overdue' : null,
      semantics:
          'งานวันนี้ $taskTotal งาน'
          '${overdue > 0 ? ' เลยกำหนด $overdue งาน' : ''}',
      onTap: onOpenTasks,
    );
    final events = _TileSpec(
      fill: t.raised,
      ink: t.ink,
      valueInk: t.inkOf(timeAccent),
      secondaryInk: t.ink2,
      shadow: t.shadowCard,
      label: 'นัดหมาย',
      value: (progress) => '${(eventTotal * progress).round()}',
      finalValue: '$eventTotal',
      note: switch (next) {
        null => 'ไม่มีนัดเหลือ',
        _ when next.ongoing => 'กำลังเกิดขึ้น',
        _ => 'ถัดไป $nextLabel',
      },
      semantics:
          'นัดหมาย $eventTotal นัด '
          '${switch (next) {
            null => 'ไม่มีนัดเหลือวันนี้',
            _ when next.ongoing => 'มีนัดกำลังเกิดขึ้น',
            _ => 'นัดถัดไป $nextLabel',
          }}',
      onTap: onOpenEvents,
    );
    final amount = digest.upcomingChargeTotal;
    final charges = _TileSpec(
      fill: subAccent.hex,
      ink: t.inkOnAccent,
      label: 'ใกล้ตัดเงิน',
      value: (progress) => formatBaht(amount * progress),
      finalValue: formatBaht(amount),
      note:
          '${digest.upcomingChargeCount} บริการ · '
          '$upcomingChargeWindowDays วัน',
      semantics:
          'ใกล้ตัดเงิน ${formatBaht(amount)} '
          'ใน $upcomingChargeWindowDays วันข้างหน้า '
          'จาก ${digest.upcomingChargeCount} บริการ',
      onTap: onOpenCharges,
    );
    final specs = [tasks, events, if (showCharges) charges];

    return LayoutBuilder(
      builder: (context, constraints) {
        final half = (constraints.maxWidth - _gap) / 2;
        final roomy = specs.every((spec) => spec.widthNeeded(context) <= half);

        if (!roomy) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, spec) in specs.indexed) ...[
                if (index > 0) const SizedBox(height: _gap),
                _Tile(spec: spec, count: count),
              ],
            ],
          );
        }

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: _tallTileHeight),
                  child: _Tile(spec: tasks, count: count),
                ),
              ),
              const SizedBox(width: _gap),
              Expanded(
                child: showCharges
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _Tile(spec: events, count: count),
                          ),
                          const SizedBox(height: _gap),
                          Expanded(
                            child: _Tile(spec: charges, count: count),
                          ),
                        ],
                      )
                    : _Tile(spec: events, count: count),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// ตัวเลขเด่นไม่ขยายเกินนี้ — ใหญ่อยู่แล้ว ขยายต่อจะไม่พอวางในกล่อง
const _numberMaxTextScale = 1.3;

/// ระยะขอบในกล่อง
const _tilePadding = 16.0;

/// ระยะขอบซ้ายขวาของป้ายเลยกำหนดในกล่องงานวันนี้
const _badgePadding = 10.0;

/// ทุกอย่างที่กล่องหนึ่งต้องวาด
class _TileSpec {
  const _TileSpec({
    required this.fill,
    required this.ink,
    required this.label,
    required this.value,
    required this.finalValue,
    required this.semantics,
    required this.onTap,
    this.valueInk,
    this.secondaryInk,
    this.shadow = const [],
    this.note,
    this.badge,
    this.big = false,
  });

  final Color fill;
  final Color ink;

  /// สีของตัวเลข ไม่ส่ง = [ink]
  final Color? valueInk;

  /// สีของป้ายและข้อความรอง ไม่ส่ง = [ink]
  final Color? secondaryInk;
  final List<BoxShadow> shadow;
  final String label;

  /// ตัวเลขที่ความคืบหน้าของการนับขึ้น 0–1
  final String Function(double progress) value;

  /// ตัวเลขจริง ใช้วัดความกว้าง ไม่ให้การจัดวางสลับกลางการนับ
  final String finalValue;
  final String? note;

  /// ป้ายพื้นเกือบดำใต้ป้ายชื่อ เช่น "เลยกำหนด 2"
  final String? badge;

  /// กล่องสูงสองแถว: ไอคอนด้านบน ตัวเลขใหญ่ที่สุด
  final bool big;
  final String semantics;
  final VoidCallback onTap;

  TextStyle valueStyle(TextTheme text) => big
      ? text.displayLarge!
      : text.displaySmall!.copyWith(fontWeight: FontWeight.w800);

  TextStyle labelStyle(TextTheme text) =>
      big ? text.bodyLarge! : text.labelMedium!;

  TextStyle noteStyle(TextTheme text) => text.bodySmall!;

  TextStyle badgeStyle(TextTheme text) => text.labelMedium!;

  /// ความกว้างที่ทุกบรรทัดในกล่องอยู่บรรทัดเดียวได้
  double widthNeeded(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final widths = [
      singleLineWidth(
        context,
        finalValue,
        valueStyle(text),
        maxScaleFactor: _numberMaxTextScale,
      ),
      singleLineWidth(context, label, labelStyle(text)),
      if (note case final note?)
        singleLineWidth(context, note, noteStyle(text)),
      if (badge case final badge?)
        singleLineWidth(context, badge, badgeStyle(text)) + _badgePadding * 2,
    ];
    return widths.reduce(math.max) + _tilePadding * 2;
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.spec, required this.count});

  final _TileSpec spec;
  final Animation<double> count;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final shape = BorderRadius.circular(radiusTile);
    final secondary = spec.secondaryInk ?? spec.ink;

    final number = MediaQuery.withClampedTextScaling(
      maxScaleFactor: _numberMaxTextScale,
      child: AnimatedBuilder(
        animation: count,
        builder: (context, _) => Text(
          spec.value(count.value),
          maxLines: 1,
          style: spec
              .valueStyle(text)
              .copyWith(color: spec.valueInk ?? spec.ink),
        ),
      ),
    );
    final label = Text(
      spec.label,
      style: spec
          .labelStyle(text)
          .copyWith(color: spec.big ? spec.ink : secondary),
    );

    final content = spec.big
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _TileIcon(fill: spec.fill, ink: spec.ink),
              const SizedBox(height: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  number,
                  label,
                  if (spec.badge case final badge?) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: _badgePadding,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: spec.ink,
                        borderRadius: BorderRadius.circular(radiusChip),
                      ),
                      child: Text(
                        badge,
                        style: spec
                            .badgeStyle(text)
                            .copyWith(color: context.tokens.overdueOnInk),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              label,
              number,
              if (spec.note case final note?)
                Text(
                  note,
                  style: spec.noteStyle(text).copyWith(color: secondary),
                ),
            ],
          );

    return Semantics(
      container: true,
      button: true,
      label: spec.semantics,
      // excludeSemantics ตัด action แตะของ InkWell ออกไปด้วย ต้องใส่คืนที่นี่
      onTap: spec.onTap,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: shape,
            boxShadow: spec.shadow,
          ),
          child: Material(
            color: spec.fill,
            borderRadius: shape,
            child: InkWell(
              borderRadius: shape,
              onTap: () {
                hapticSelect(context);
                spec.onTap();
              },
              child: Padding(
                padding: const EdgeInsets.all(_tilePadding),
                child: content,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// ไอคอนในสี่เหลี่ยมพื้นเกือบดำ มุมบนของกล่องงานวันนี้
class _TileIcon extends StatelessWidget {
  const _TileIcon({required this.fill, required this.ink});

  final Color fill;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: ink,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(Icons.check_rounded, size: 22, color: fill),
    );
  }
}
