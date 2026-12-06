import 'dart:math' as math;

import 'package:chronoshifts/core/domain/day_time.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/dashed_border.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/time/domain/conflict.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/domain/hour_grid.dart';
import 'package:chronoshifts/features/time/presentation/widgets/join_meeting.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

/// ความสูงขั้นต่ำของบล็อกเป็นเวลาบนตาราง ใช้จัดคอลัมน์ในชั้น domain
const _minBlock = Duration(
  microseconds: hourGridMinBlock * Duration.microsecondsPerHour ~/ hourHeight,
);

/// ระยะห่างระหว่างคอลัมน์ของนัดที่ทับกัน และระหว่าง Travel block กับนัด
const _gap = 6.0;
const _travelGap = 4.0;

/// ตารางรายชั่วโมงของวันหนึ่ง: เส้นชั่วโมง เส้น "ตอนนี้" และบล็อกนัดตามเวลาจริง
///
/// นัดที่ทับกันบนจอวางคู่กันตามคอลัมน์จาก `placeOnGrid` ป้ายชั่วโมงและเส้น
/// ตอนนี้เป็นของประกอบ screen reader อ่านเฉพาะบล็อกนัด ตามลำดับเวลาเริ่ม
class HourGrid extends StatelessWidget {
  const HourGrid({
    required this.events,
    required this.pairs,
    required this.projects,
    required this.now,
    required this.onOpenEvent,
    required this.onJoinMeeting,
    super.key,
  });

  /// นัดของวันที่เปิดอยู่
  final List<Event> events;

  /// คู่นัดชนของวันนั้น
  final List<ConflictPair> pairs;
  final List<Project> projects;

  /// เวลาตอนนี้ของวันที่เปิดอยู่ `null` = ไม่ได้ดูวันนี้ ไม่มีเส้นตอนนี้
  final Duration? now;
  final ValueChanged<Event> onOpenEvent;
  final ValueChanged<Uri> onJoinMeeting;

  static double _y(Duration time, BusySpan window) =>
      (time - window.from).inMicroseconds /
      Duration.microsecondsPerHour *
      hourHeight;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final labelStyle = Theme.of(
      context,
    ).textTheme.bodySmall!.copyWith(color: t.ink3);
    final window = hourGridWindow(events, minBlock: _minBlock);
    final placements = placeOnGrid(events, minBlock: _minBlock);
    final hours = (window.to - window.from).inHours;
    final gutter = math
        .max(48, singleLineWidth(context, '00:00', labelStyle) + 12)
        .toDouble();

    // บล็อกสั้นปลายวันที่ถูกยืดอาจเลยเส้นเที่ยงคืน ตารางต้องสูงพอให้วาดครบ
    final blocksBottom = placements.fold<double>(
      0,
      (bottom, p) => math.max(
        bottom,
        _y(p.event.start, window) +
            math.max(
              hourGridMinBlock,
              _y(p.event.end, window) - _y(p.event.start, window),
            ),
      ),
    );
    final height = math.max(hours * hourHeight, blocksBottom) + 8;
    final current = now;

    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final area = constraints.maxWidth - gutter;

          return Stack(
            clipBehavior: Clip.none,
            children: [
              ExcludeSemantics(
                child: Stack(
                  children: [
                    for (var hour = 0; hour <= hours; hour++) ...[
                      Positioned(
                        top: hour * hourHeight,
                        left: 0,
                        right: 0,
                        height: 1,
                        child: ColoredBox(color: t.lineSoft),
                      ),
                      if (hour < hours)
                        Positioned(
                          top: hour * hourHeight + 4,
                          left: 0,
                          child: Text(
                            formatDayTime(window.from + Duration(hours: hour)),
                            style: labelStyle,
                          ),
                        ),
                    ],
                  ],
                ),
              ),
              for (final (index, placement) in placements.indexed)
                ..._block(
                  context,
                  placement: placement,
                  order: index,
                  window: window,
                  left: gutter,
                  area: area,
                ),
              if (current != null &&
                  current >= window.from &&
                  current <= window.to)
                Positioned(
                  top: _y(current, window) - _NowLine.height / 2,
                  left: gutter - _NowLine.dot / 2,
                  right: 0,
                  child: _NowLine(time: current),
                ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _block(
    BuildContext context, {
    required GridPlacement placement,
    required int order,
    required BusySpan window,
    required double left,
    required double area,
  }) {
    final event = placement.event;
    final columns = placement.columns;
    final width = (area - _gap * (columns - 1)) / columns;
    final x = left + placement.column * (width + _gap);
    final top = _y(event.start, window);
    final blockHeight = math.max(hourGridMinBlock, _y(event.end, window) - top);
    final color = _colorOf(event);
    final projectName = _projectOf(event)?.name ?? inboxColor.name;
    final busy = event.busy;
    final travelTop = _y(
      busy.from < window.from ? window.from : busy.from,
      window,
    );
    final travelHeight = top - travelTop - _travelGap;

    return [
      if (event.start > busy.from && travelHeight > 2)
        Positioned(
          top: travelTop,
          left: x,
          width: width,
          height: travelHeight,
          child: _TravelBlock(event: event, color: color),
        ),
      Positioned(
        top: top,
        left: x,
        width: width,
        height: blockHeight,
        child: _EventBlock(
          event: event,
          order: order,
          color: color,
          projectName: projectName,
          conflicts: conflictsOf(event, pairs),
          onTap: () => onOpenEvent(event),
          onJoinMeeting: onJoinMeeting,
        ),
      ),
    ];
  }

  Project? _projectOf(Event event) {
    for (final project in projects) {
      if (project.id == event.projectId) return project;
    }
    return null;
  }

  PaletteColor _colorOf(Event event) {
    final project = _projectOf(event);
    return project == null ? inboxColor : paletteColorOf(project.color);
  }
}

/// คำอ่านของบล็อกนัดสำหรับ screen reader: ชื่อ เวลา ประเภท โปรเจกต์
/// เวลาออกเดินทาง และนัดที่ชนครบทุกใบ
String eventBlockLabel({
  required Event event,
  required String projectName,
  required List<Event> conflicts,
}) {
  final leaveAt = event.busy.from;
  final travel = event.travelMinutes;
  final others = [for (final other in conflicts) '“${other.title}”'];
  return [
    event.title,
    '${formatDayTime(event.start)} ถึง ${formatDayTime(event.end)}',
    event.kind.label,
    projectName,
    if (event.start > leaveAt)
      'ออกเดินทาง ${formatDayTime(leaveAt)} เดินทาง $travel นาที',
    if (others.isNotEmpty) 'ชนกับ ${others.join(' และ ')}',
  ].join(', ');
}

/// ป้ายบนบล็อกของนัดที่ชน: ชื่อนัดเดียว หรือจำนวนนัดเมื่อชนหลายใบ
String conflictChipLabel(List<Event> conflicts) => conflicts.length == 1
    ? 'ชนกับ “${conflicts.single.title}”'
    : 'ชนกับ ${conflicts.length} นัด';

/// บล็อกของนัดหนึ่งนัด พื้นสีโปรเจกต์ (กล่องเข้าเป็นสีเทา) แตะแล้วเปิดฟอร์ม
///
/// บล็อกสูงตามเวลานัด ข้อความใส่เท่าที่พอ: ชื่อก่อน แล้วป้าย "ชนกับ …" แล้ว
/// เวลาและประเภท (เวลาดูจากเส้นชั่วโมงได้ นัดชนดูจากที่อื่นไม่ได้) ถ้าป้าย
/// ไม่พอที่ ไอคอนเตือนขึ้นหน้าชื่อแทน ไม่ปล่อยให้บอกด้วยสีอย่างเดียว
/// คำอ่านของ screen reader ครบเสมอไม่ว่าบล็อกจะเตี้ยหรือแคบแค่ไหน
class _EventBlock extends StatelessWidget {
  const _EventBlock({
    required this.event,
    required this.order,
    required this.color,
    required this.projectName,
    required this.conflicts,
    required this.onTap,
    required this.onJoinMeeting,
  });

  final Event event;

  /// ลำดับตามเวลาเริ่ม screen reader อ่านตามนี้ ไม่ใช่ซ้ายไปขวา — นัดที่มี
  /// เวลาเดินทางได้คอลัมน์ซ้ายทั้งที่ตัวนัดเริ่มทีหลังนัดในคอลัมน์ขวาได้
  final int order;
  final PaletteColor color;
  final String projectName;
  final List<Event> conflicts;
  final VoidCallback onTap;
  final ValueChanged<Uri> onJoinMeeting;

  static const _radius = 16.0;
  static const _padding = EdgeInsets.fromLTRB(10, 5, 8, 5);

  /// ข้อความต้องเหลือกว้างอย่างน้อยเท่านี้ ไม่งั้นปุ่มเข้าประชุมเหลือแค่ไอคอน
  static const _minTextWidth = 64.0;

  static double _lineHeight(BuildContext context, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: 'ชั่วโมง', style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final height = painter.height;
    painter.dispose();
    return height;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final fill = color.hex;
    final ink = t.inkOnFill(fill);
    final edge = t.fillEdgeOf(color);
    final meetingUri = event.meetingUri;
    final titleStyle = text.labelLarge!.copyWith(color: ink);
    final metaStyle = text.bodySmall!.copyWith(
      color: ink,
      fontWeight: FontWeight.w600,
    );
    final chipStyle = text.labelSmall!.copyWith(
      color: t.overdueOnInk,
      fontWeight: FontWeight.w700,
    );
    final label = eventBlockLabel(
      event: event,
      projectName: projectName,
      conflicts: conflicts,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final available = constraints.maxHeight - _padding.vertical;
        final fullJoinWidth = _JoinArea.fullWidth(context, chipStyle);
        // แคบจนวางแม้แต่ไอคอนไม่ได้ (นัดซ้อนกันหลายใบ) ปุ่มย้ายไปอยู่ใน
        // เมนู action ของ screen reader และในฟอร์มของนัดยังมีลิงก์อยู่
        final join = meetingUri == null
            ? null
            : width - _padding.horizontal - fullJoinWidth >=
                  scaledLength(context, _minTextWidth)
            ? _JoinSize.full
            : width >= _JoinArea.minWidth + _padding.left + 8
            ? _JoinSize.icon
            : null;
        final joinWidth = switch (join) {
          _JoinSize.full => fullJoinWidth,
          _JoinSize.icon => _JoinArea.minWidth,
          null => 0.0,
        };
        final textWidth = width - _padding.horizontal - joinWidth;

        // ใส่ทีละบรรทัดตามลำดับความสำคัญ ตราบที่ยังพอสูง
        final titleHeight = _lineHeight(context, titleStyle);
        final metaHeight = _lineHeight(context, metaStyle);
        final chipHeight = _lineHeight(context, chipStyle) + 4;
        var used = titleHeight;
        final chipFits =
            conflicts.isNotEmpty &&
            used + 3 + chipHeight <= available &&
            textWidth >= scaledLength(context, 48);
        if (chipFits) used += 3 + chipHeight;
        final showMeta = used + metaHeight <= available;
        if (showMeta) used += metaHeight;
        final titleLines = used + titleHeight <= available ? 2 : 1;

        final content = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (conflicts.isNotEmpty && !chipFits) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.warning_amber_rounded,
                      size: 14,
                      color: ink,
                    ),
                  ),
                  const SizedBox(width: 3),
                ],
                Expanded(
                  child: Text(
                    event.title,
                    maxLines: titleLines,
                    overflow: TextOverflow.ellipsis,
                    style: titleStyle,
                  ),
                ),
              ],
            ),
            if (showMeta)
              Text(
                '${formatDayTime(event.start)}–${formatDayTime(event.end)}'
                ' · ${event.kind.label}',
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: metaStyle,
              ),
            if (chipFits)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: _ConflictChip(
                  label: conflictChipLabel(conflicts),
                  style: chipStyle,
                ),
              ),
          ],
        );

        return Semantics(
          container: true,
          // ต้องอยู่บนโหนดของบล็อกเอง Semantics ที่ไม่ใช่ container ข้างนอก
          // จะถูกรวมขึ้นไปที่โหนดแม่ ลำดับไม่มีผลกับบล็อก
          sortKey: OrdinalSortKey(order.toDouble()),
          button: true,
          label: label,
          customSemanticsActions: join == null && meetingUri != null
              ? {
                  const CustomSemanticsAction(
                    label: joinMeetingLabel,
                  ): () =>
                      onJoinMeeting(meetingUri),
                }
              : null,
          child: Material(
            color: fill,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(_radius),
              side: edge == null ? BorderSide.none : BorderSide(color: edge),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: ExcludeSemantics(
                      // วัดแล้วว่าพอ แต่กันไว้อีกชั้น: ส่วนที่เกินถูกตัดทิ้ง
                      // แทนการล้นออกนอกบล็อก
                      child: ClipRect(
                        child: OverflowBox(
                          alignment: Alignment.topLeft,
                          minWidth: 0,
                          maxWidth: math.max(width - joinWidth, 40),
                          minHeight: 0,
                          maxHeight: double.infinity,
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              _padding.left,
                              _padding.top,
                              join == null ? _padding.right : 0,
                              _padding.bottom,
                            ),
                            child: content,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (join != null && meetingUri != null)
                    _JoinArea(
                      size: join,
                      width: joinWidth,
                      style: chipStyle,
                      onTap: () => onJoinMeeting(meetingUri),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

enum _JoinSize { full, icon }

/// ปุ่มเข้าประชุมทางขวาของบล็อก รับแตะเต็มความสูงของบล็อก
///
/// บล็อกเตี้ยสุด 44 วางปุ่มสูง 48 ไม่ได้ จึงให้ทั้งแถบขวาเป็นเป้าแตะแทน
/// ปุ่มที่วาดอยู่กลางแถบ ข้อความไม่พอวางเหลือแค่ไอคอน แต่ยังมีชื่อให้ screen
/// reader อ่าน
class _JoinArea extends StatelessWidget {
  const _JoinArea({
    required this.size,
    required this.width,
    required this.style,
    required this.onTap,
  });

  final _JoinSize size;
  final double width;
  final TextStyle style;
  final VoidCallback onTap;

  static const minWidth = 48.0;

  static const _fullPadding = EdgeInsets.symmetric(horizontal: 10, vertical: 6);
  static const _iconSize = 16.0;
  static const _iconGap = 5.0;
  static const _margin = 6.0;

  /// ความกว้างของแถบเมื่อมีคำ "เข้าประชุม" ณ ขนาดตัวอักษรปัจจุบัน
  ///
  /// ปัดขึ้นอีกนิด ความกว้างข้อความที่วัดได้เป็นเศษ แต่ตอนวาดจริงปัดเป็นพิกเซล
  static double fullWidth(BuildContext context, TextStyle style) =>
      (singleLineWidth(context, joinMeetingLabel, style) +
              _fullPadding.horizontal +
              _iconSize +
              _iconGap +
              _margin)
          .ceilToDouble() +
      2;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final fg = t.heroStripInk;

    return Semantics(
      container: true,
      button: true,
      label: joinMeetingLabel,
      child: GestureDetector(
        // แตะปุ่มนี้ต้องไม่เปิดฟอร์มของบล็อกไปด้วย
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ExcludeSemantics(
          child: SizedBox(
            width: width,
            child: Center(
              child: Container(
                padding: size == _JoinSize.full
                    ? _fullPadding
                    : const EdgeInsets.all(7),
                margin: const EdgeInsets.only(right: _margin),
                decoration: BoxDecoration(
                  color: t.inkOnAccent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.videocam_rounded, size: _iconSize, color: fg),
                    if (size == _JoinSize.full) ...[
                      const SizedBox(width: _iconGap),
                      Flexible(
                        child: Text(
                          joinMeetingLabel,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.clip,
                          style: style.copyWith(color: fg),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// ป้าย "ชนกับ …" พื้นเกือบดำบนบล็อกสีสด อ่านออกบนทุกสีโปรเจกต์
class _ConflictChip extends StatelessWidget {
  const _ConflictChip({required this.label, required this.style});

  final String label;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: t.inkOnAccent,
        borderRadius: BorderRadius.circular(radiusChip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.warning_amber_rounded, size: 12, color: style.color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
        ],
      ),
    );
  }
}

/// Travel block เหนือนัดออนไซต์: กรอบเส้นประลายทแยงสีโปรเจกต์
///
/// เป็นภาพประกอบ เวลาออกเดินทางอยู่ในคำอ่านของบล็อกนัดแล้ว
/// ลายวางบนพื้นการ์ด ไม่ใช่พื้นหลังของจอ เพราะสีตัวอักษร (`inkOf`) ถูกเลือก
/// ให้อ่านออกบนพื้นอ่อนเหนือพื้นการ์ด บนพื้นหลังของธีมสว่างสีอ่อนบางสีตกเกณฑ์
class _TravelBlock extends StatelessWidget {
  const _TravelBlock({required this.event, required this.color});

  final Event event;
  final PaletteColor color;

  static const _radius = 14.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final ink = t.inkOf(color);
    final text = Theme.of(context).textTheme;
    final leaveStyle = text.bodySmall!.copyWith(
      color: ink,
      fontWeight: FontWeight.w600,
    );
    final lengthStyle = text.bodySmall!.copyWith(color: ink);

    return ExcludeSemantics(
      child: DashedBorder(
        color: ink,
        radius: _radius,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_radius),
          child: CustomPaint(
            painter: _HatchPainter(base: t.surface, color: t.surfaceOf(color)),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final available = constraints.maxHeight - 8;
                final line = _EventBlock._lineHeight(context, leaveStyle);
                final lines = available >= line * 2
                    ? 2
                    : available >= line
                    ? 1
                    : 0;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (lines >= 1)
                        Text(
                          'ออกเดินทาง ${formatDayTime(event.busy.from)}',
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: leaveStyle,
                        ),
                      if (lines >= 2)
                        Text(
                          'เดินทาง ${event.travelMinutes} นาที',
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: lengthStyle,
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// ลายทแยงของ Travel block
class _HatchPainter extends CustomPainter {
  const _HatchPainter({required this.base, required this.color});

  final Color base;
  final Color color;

  static const _spacing = 16.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = base);
    final paint = Paint()
      ..color = color
      ..strokeWidth = 6;
    for (var x = -size.height; x < size.width; x += _spacing) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_HatchPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.base != base;
}

/// เส้น "ตอนนี้" สี Today พร้อมป้ายเวลาที่ปลายขวา
class _NowLine extends StatelessWidget {
  const _NowLine({required this.time});

  final Duration time;

  static const dot = 10.0;
  static const height = 22.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final ink = t.accentInk(todayAccent);

    return IgnorePointer(
      child: ExcludeSemantics(
        child: SizedBox(
          height: height,
          child: Row(
            children: [
              Container(
                width: dot,
                height: dot,
                decoration: BoxDecoration(shape: BoxShape.circle, color: ink),
              ),
              Expanded(
                child: SizedBox(height: 2, child: ColoredBox(color: ink)),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: todayAccent.hex,
                  borderRadius: BorderRadius.circular(radiusChip),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  // ป้ายสูงเท่าเส้นตายตัว จึงไม่ขยายตามตัวอักษร เวลาเดียวกันมี
                  // อยู่ในบล็อกนัดที่อ่านออกเสียงได้แล้ว
                  child: MediaQuery.withNoTextScaling(
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        formatDayTime(time),
                        style: Theme.of(context).textTheme.labelSmall!.copyWith(
                          color: t.inkOnAccent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
