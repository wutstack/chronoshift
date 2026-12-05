import 'dart:async';

import 'package:chronoshifts/core/domain/day_time.dart';
import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_money_format.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/presentation/cubit/tasks_cubit.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_card.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_sheet_launcher.dart';
import 'package:chronoshifts/features/sub/domain/subscription_summary.dart';
import 'package:chronoshifts/features/sub/presentation/sub_category_style.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_card.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_sheet_launcher.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/presentation/event_kind_style.dart';
import 'package:chronoshifts/features/time/presentation/widgets/event_sheet_launcher.dart';
import 'package:chronoshifts/features/time/presentation/widgets/join_meeting.dart';
import 'package:chronoshifts/features/today/domain/today_digest.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// สีและชื่อของโปรเจกต์ที่งานหรือนัดสังกัด
///
/// ไม่มีโปรเจกต์ หรือโปรเจกต์ถูกลบไปแล้วจากอีกเครื่อง แสดงเป็นกล่องเข้า
/// กติกาเดียวกับ Space
({PaletteColor color, String name}) projectLook(
  List<Project> projects,
  String? projectId,
) {
  for (final project in projects) {
    if (project.id == projectId) {
      return (color: paletteColorOf(project.color), name: project.name);
    }
  }
  return (color: inboxColor, name: inboxColor.name);
}

/// ตัวเลขสรุปบนสุดของ Today — งาน นัดหมาย และยอดใกล้ตัดเงิน
///
/// แต่ละช่องอ่านออกเสียงเป็นประโยคเดียว ไม่ใช่ตัวเลขลอย ๆ ตามด้วยป้าย
/// จอแคบหรือตัวอักษรใหญ่จนช่องแคบกว่า [_minTileWidth] ให้เรียงเป็นแถวแทน
/// เพราะคำไทยในช่องแคบจะหักกลางคำ
class TodaySummary extends StatelessWidget {
  const TodaySummary({
    required this.digest,
    required this.showCharges,
    super.key,
  });

  final TodayDigest digest;
  final bool showCharges;

  static const _minTileWidth = 100.0;
  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final next = digest.nextEvent;
    final overdue = digest.overdueTaskCount;

    final tiles = <_SummaryItem>[
      _SummaryItem(
        lens: Lens.space,
        value: '${digest.tasks.total}',
        label: 'งานวันนี้',
        note: overdue > 0 ? 'เลยกำหนด $overdue' : 'ไม่มีงานเลยกำหนด',
        noteColor: overdue > 0 ? t.statusOverdueFg : t.ink2,
        semantics:
            'งานวันนี้ ${digest.tasks.total} งาน'
            '${overdue > 0 ? ' เลยกำหนด $overdue งาน' : ''}',
      ),
      _SummaryItem(
        lens: Lens.time,
        value: '${digest.events.length}',
        label: 'นัดหมาย',
        note: next == null
            ? 'ไม่มีนัดเหลือ'
            : next.ongoing
            ? 'กำลังเกิดขึ้น'
            : 'ถัดไป ${formatDayTime(next.item.event.start)}',
        noteColor: t.ink2,
        semantics:
            'นัดหมาย ${digest.events.length} นัด '
            '${next == null
                ? 'ไม่มีนัดเหลือวันนี้'
                : next.ongoing
                ? 'มีนัดกำลังเกิดขึ้น'
                : 'นัดถัดไป ${formatDayTime(next.item.event.start)}'}',
      ),
      if (showCharges)
        _SummaryItem(
          lens: Lens.sub,
          value: formatBaht(digest.upcomingChargeTotal),
          label: 'ใกล้ตัดเงิน',
          note: '$upcomingChargeWindowDays วันข้างหน้า',
          noteColor: t.ink2,
          semantics:
              'ใกล้ตัดเงิน ${formatBaht(digest.upcomingChargeTotal)} '
              'ใน $upcomingChargeWindowDays วันข้างหน้า '
              'จาก ${digest.upcomingChargeCount} บริการ',
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width =
            (constraints.maxWidth - _gap * (tiles.length - 1)) / tiles.length;
        final roomy = width >= scaledLength(context, _minTileWidth);

        if (roomy) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, tile) in tiles.indexed) ...[
                  if (index > 0) const SizedBox(width: _gap),
                  Expanded(child: _SummaryTile(item: tile)),
                ],
              ],
            ),
          );
        }

        return _TodayCard(
          children: [for (final tile in tiles) _SummaryRow(item: tile)],
        );
      },
    );
  }
}

class _SummaryItem {
  const _SummaryItem({
    required this.lens,
    required this.value,
    required this.label,
    required this.note,
    required this.noteColor,
    required this.semantics,
  });

  final Lens lens;
  final String value;
  final String label;
  final String note;
  final Color noteColor;
  final String semantics;
}

class _SummaryIcon extends StatelessWidget {
  const _SummaryIcon({required this.lens});

  final Lens lens;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: t.surfaceOf(lens.accent),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Icon(lens.icon, size: 16, color: t.inkOf(lens.accent)),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({required this.item});

  final _SummaryItem item;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;

    return Semantics(
      container: true,
      label: item.semantics,
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.fromLTRB(11, 11, 11, 10),
          decoration: BoxDecoration(
            color: t.surface,
            border: Border.all(color: t.line),
            borderRadius: BorderRadius.circular(radiusCard),
            boxShadow: t.shadowCard,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SummaryIcon(lens: item.lens),
              const SizedBox(height: 8),
              Text(item.value, maxLines: 1, style: text.titleMedium),
              Text(item.label, style: text.labelSmall!.copyWith(color: t.ink2)),
              const SizedBox(height: 3),
              Text(
                item.note,
                style: text.labelSmall!.copyWith(color: item.noteColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.item});

  final _SummaryItem item;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Semantics(
      container: true,
      label: item.semantics,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 11, 14, 11),
          child: Row(
            children: [
              _SummaryIcon(lens: item.lens),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.label, style: text.bodyMedium),
                    Text(
                      item.note,
                      style: text.labelSmall!.copyWith(color: item.noteColor),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(item.value, style: text.titleMedium),
            ],
          ),
        ),
      ),
    );
  }
}

/// การ์ดของนัดถัดไป — สิ่งที่ต้องรู้ก่อนออกจากบ้าน
///
/// พื้นไล่เฉดและสีทุกสีบนการ์ดมาจาก token `hero*` ของธีม ซึ่ง `contrast_test`
/// ตรวจว่าผ่าน 4.5:1 ที่ทั้งสองปลายของเฉด
class NextEventCard extends StatelessWidget {
  const NextEventCard({required this.next, required this.projects, super.key});

  final TodayNextEvent next;
  final List<Project> projects;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final item = next.item;
    final event = item.event;
    final project = projectLook(projects, event.projectId);
    final leaveAt = item.leaveAt;
    final meetingUri = event.meetingUri;
    final shape = BorderRadius.circular(radiusCard);
    final when = next.ongoing
        ? 'กำลังเกิดขึ้น · ถึง ${formatDayTime(event.end)}'
        : 'ถัดไป · อีก ${formatDayLength(next.startsIn)}';

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: DecoratedBox(
        decoration: BoxDecoration(borderRadius: shape, boxShadow: t.heroShadow),
        child: Material(
          type: MaterialType.transparency,
          child: Ink(
            decoration: BoxDecoration(
              gradient: t.heroGradient,
              borderRadius: shape,
            ),
            child: Semantics(
              button: true,
              child: InkWell(
                borderRadius: shape,
                onTap: () => unawaited(openEventSheet(context, event: event)),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _Chip(
                            label: when,
                            background: t.heroSunk,
                            foreground: t.heroInk,
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                event.kind.icon,
                                size: 14,
                                color: t.heroInk2,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                event.kind.label,
                                style: text.labelSmall!.copyWith(
                                  color: t.heroInk2,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      Text(
                        event.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleMedium!.copyWith(color: t.heroInk),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${formatDayTime(event.start)}–'
                        '${formatDayTime(event.end)} · ${project.name}',
                        style: text.labelSmall!.copyWith(color: t.heroInk2),
                      ),
                      if (leaveAt != null) ...[
                        const SizedBox(height: 10),
                        _HeroPanel(
                          // สองก้อนแยกกัน ไม่พอบรรทัดเดียวให้ลงบรรทัดใหม่
                          // ทั้งก้อน ไม่ใช่หัก "เวลาเดิน/ทาง" กลางคำ (docs/
                          // troubleshooting/thai-text-squeezed-beside-controls.md)
                          child: Wrap(
                            spacing: 10,
                            runSpacing: 2,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.directions_walk_rounded,
                                    size: 15,
                                    color: t.heroInk,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'ออกเดินทาง ${formatDayTime(leaveAt)}',
                                    style: text.labelMedium!.copyWith(
                                      color: t.heroInk,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                'เวลาเดินทาง ${event.travelMinutes} นาที',
                                style: text.labelMedium!.copyWith(
                                  color: t.heroInk2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (item.conflictWith case final other?) ...[
                        const SizedBox(height: 8),
                        // สีเตือนของธีมอ่านไม่ออกบนพื้นน้ำเงิน ใช้พื้นแดงทึบแทน
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: t.statusOverdueFill,
                            borderRadius: BorderRadius.circular(
                              radiusStatusChip,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(8, 5, 10, 5),
                            child: _ConflictLine(
                              title: other.title,
                              color: t.inkOnAccent,
                            ),
                          ),
                        ),
                      ],
                      if (meetingUri != null) ...[
                        const SizedBox(height: 6),
                        JoinMeetingButton(
                          background: t.heroInk,
                          foreground: t.heroButtonInk,
                          onTap: () =>
                              unawaited(joinMeeting(context, meetingUri)),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// แถบจมบนการ์ดนัดถัดไป เช่น เวลาออกเดินทาง
class _HeroPanel extends StatelessWidget {
  const _HeroPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: context.tokens.heroSunk,
        borderRadius: BorderRadius.circular(radiusButton),
      ),
      child: child,
    );
  }
}

/// หัวหมวด: ชื่อหมวดเป็นหัวข้อ พร้อมทางไปที่ Lens ต้นทาง
class TodaySectionHeader extends StatelessWidget {
  const TodaySectionHeader({
    required this.title,
    required this.count,
    required this.lens,
    required this.onOpen,
    super.key,
  });

  final String title;
  final int count;
  final Lens lens;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final ink = t.inkOf(lens.accent);

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 14, 0, 2),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              // Android ประกาศ heading จาก headingLevel เท่านั้น
              // (docs/troubleshooting/talkback-heading-not-announced.md)
              container: true,
              header: true,
              headingLevel: 2,
              label: '$title $count รายการ',
              child: ExcludeSemantics(
                child: Row(
                  children: [
                    Flexible(child: Text(title, style: text.titleMedium)),
                    const SizedBox(width: 7),
                    Container(
                      constraints: const BoxConstraints(minWidth: 22),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: t.sunk,
                        borderRadius: BorderRadius.circular(radiusChip),
                      ),
                      child: Text(
                        '$count',
                        textAlign: TextAlign.center,
                        style: text.labelSmall!.copyWith(color: t.ink2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Semantics(
            // ไม่มี container ป้ายและ action แตะจะไปรวมกับแถวหัวหมวดทั้งแถว
            // TalkBack จะไฮไลต์ทั้งแถว และแตะกลางกรอบนั้นแล้วไม่โดนปุ่ม
            container: true,
            button: true,
            label: 'เปิด ${lens.label}',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                hapticSelect(context);
                onOpen();
              },
              child: MinTapTarget(
                child: ExcludeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // ไม่ใช้ชื่อ Lens ซ้ำกับแถบล่าง ชื่อหมวดบอกอยู่แล้ว
                        // ว่าไปที่ไหน ส่วน screen reader ได้ยิน "เปิด …"
                        Text(
                          'ดูทั้งหมด',
                          style: text.labelMedium!.copyWith(color: ink),
                        ),
                        Icon(Icons.chevron_right_rounded, size: 18, color: ink),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// งานวันนี้ในการ์ดเดียว คั่นด้วยเส้นบางแบบกลุ่มของ Space
///
/// งานที่ติ๊กจากหน้านี้ไม่หายวับ: ช่องติ๊กเปลี่ยนเป็นติ๊กแล้วก่อน แล้วแถวยุบลง
/// ตามตำแหน่งเดิม ส่วนงานที่ออกจากรายการด้วยเหตุอื่น เช่น ถูกเลื่อนวันจาก Lens
/// อื่น หายทันที ผู้ใช้ที่ตั้งลดการเคลื่อนไหวเห็นงานที่ติ๊กหายทันทีเช่นกัน
class TodayTaskList extends StatefulWidget {
  const TodayTaskList({
    required this.tasks,
    required this.projects,
    required this.onMore,
    super.key,
  });

  final TodayList<TodayTask> tasks;
  final List<Project> projects;
  final VoidCallback onMore;

  @override
  State<TodayTaskList> createState() => _TodayTaskListState();
}

class _TodayTaskListState extends State<TodayTaskList>
    with TickerProviderStateMixin {
  /// งานที่ผู้ใช้เพิ่งติ๊กจากหน้านี้ และยังรอให้หลุดจากรายการ
  final _ticked = <String>{};

  /// งานที่ติ๊กแล้วหลุดจากรายการแล้ว กำลังยุบอยู่ที่ตำแหน่งเดิม
  final _leaving = <String, _LeavingRow>{};

  /// ไม่มีแอนิเมชัน = แถวที่ไม่ได้กำลังยุบ ห่อแบบเดียวกันเพื่อให้ element เดิม
  /// ถูกใช้ต่อ ช่องติ๊กจะได้เคลื่อนจากยังไม่ติ๊กไปติ๊กแล้วจริง
  static const _shown = AlwaysStoppedAnimation<double>(1);

  @override
  void didUpdateWidget(TodayTaskList oldWidget) {
    super.didUpdateWidget(oldWidget);
    final present = {for (final row in widget.tasks.items) row.task.id};

    // กลับมาอยู่ในรายการ เช่น ยกเลิกติ๊กจาก Space ระหว่างกำลังยุบ
    for (final id in _leaving.keys.where(present.contains).toList()) {
      _leaving.remove(id)!.dispose();
    }

    // ลดการเคลื่อนไหว: ไม่มีแถวค้าง หายทันทีแบบเดียวกับ Duration.zero
    // (docs/troubleshooting/animated-switcher-zero-duration-overlap.md)
    final animate = !MediaQuery.disableAnimationsOf(context);
    for (final (index, row) in oldWidget.tasks.items.indexed) {
      final id = row.task.id;
      if (present.contains(id) || !_ticked.remove(id) || !animate) continue;
      final controller = AnimationController(
        vsync: this,
        duration: motionCollapse,
      );
      _leaving[id] = _LeavingRow(
        row: row,
        index: index,
        controller: controller,
      );
      unawaited(controller.forward().whenComplete(() => _finish(id)));
    }
  }

  void _finish(String id) {
    if (!mounted) return;
    final leaving = _leaving[id];
    if (leaving == null) return;
    setState(() => _leaving.remove(id));
    leaving.dispose();
  }

  @override
  void dispose() {
    for (final leaving in _leaving.values) {
      leaving.dispose();
    }
    super.dispose();
  }

  void _tick(TodayTask row) {
    _ticked.add(row.task.id);
    unawaited(context.read<TasksCubit>().toggleDone(row.task));
  }

  Widget _row(TodayTask row, {_LeavingRow? leaving}) {
    return _CollapsingRow(
      key: ValueKey(row.task.id),
      sizeFactor: leaving?.sizeFactor ?? _shown,
      interactive: leaving == null,
      child: _TaskRow(
        row: row,
        done: leaving != null,
        project: projectLook(widget.projects, row.task.projectId),
        onToggle: () => _tick(row),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tasks = widget.tasks;
    if (tasks.isEmpty && _leaving.isEmpty) {
      return const _TodayCard(
        children: [_EmptyLine(text: 'วันนี้ไม่มีงานค้าง')],
      );
    }

    final rows = [for (final row in tasks.items) _row(row)];
    final leaving = _leaving.values.toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    for (final item in leaving) {
      rows.insert(
        item.index.clamp(0, rows.length),
        _row(item.row, leaving: item),
      );
    }

    return _TodayCard(
      children: [
        ...rows,
        if (tasks.more > 0) _MoreLine(count: tasks.more, onTap: widget.onMore),
      ],
    );
  }
}

/// แถวที่ติ๊กแล้วและกำลังยุบ พร้อมตำแหน่งเดิมในรายการ
class _LeavingRow {
  _LeavingRow({
    required this.row,
    required this.index,
    required this.controller,
  }) : _curve = CurvedAnimation(
         parent: controller,
         // ให้เห็นเครื่องหมายถูกก่อนแล้วค่อยยุบ
         curve: const Interval(0.4, 1, curve: Curves.easeInOut),
       );

  final TodayTask row;
  final int index;
  final AnimationController controller;
  final CurvedAnimation _curve;

  /// 1 = สูงเต็มแถว ลดลงเป็น 0 เมื่อยุบเสร็จ
  late final Animation<double> sizeFactor = ReverseAnimation(_curve);

  void dispose() {
    _curve.dispose();
    controller.dispose();
  }
}

/// ห่อแถวงานทุกแถวด้วยโครงเดียวกัน ไม่ว่าจะกำลังยุบหรือไม่
class _CollapsingRow extends StatelessWidget {
  const _CollapsingRow({
    required this.sizeFactor,
    required this.interactive,
    required this.child,
    super.key,
  });

  final Animation<double> sizeFactor;

  /// แถวที่กำลังยุบแตะไม่ได้ และ screen reader ไม่อ่าน เพราะงานเสร็จไปแล้ว
  final bool interactive;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !interactive,
      child: ExcludeSemantics(
        excluding: !interactive,
        child: SizeTransition(
          sizeFactor: sizeFactor,
          alignment: Alignment.topLeft,
          child: FadeTransition(opacity: sizeFactor, child: child),
        ),
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.row,
    required this.done,
    required this.project,
    required this.onToggle,
  });

  final TodayTask row;
  final bool done;
  final ({PaletteColor color, String name}) project;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final task = row.task;
    final colors = switch (row.status) {
      TodayTaskStatus.overdue => (bg: t.statusOverdueBg, fg: t.statusOverdueFg),
      TodayTaskStatus.due => (bg: t.statusActiveBg, fg: t.statusActiveFg),
      TodayTaskStatus.inProgress => (bg: t.statusNoneBg, fg: t.statusNoneFg),
    };

    return Semantics(
      button: true,
      child: InkWell(
        onTap: () => unawaited(openTaskSheet(context, task: task)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: TaskDoneBox(
                done: done,
                accent: project.color,
                taskTitle: task.title,
                onToggle: onToggle,
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(2, 14, 14, 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium,
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _Chip(
                          label: row.label,
                          background: colors.bg,
                          foreground: colors.fg,
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ProjectDot(color: project.color, size: 7),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                project.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.labelSmall!.copyWith(color: t.ink2),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// นัดทั้งหมดของวันนี้ เรียงตามเวลา
class TodayEventList extends StatelessWidget {
  const TodayEventList({
    required this.events,
    required this.next,
    required this.projects,
    super.key,
  });

  final List<TodayEvent> events;
  final TodayNextEvent? next;
  final List<Project> projects;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return const _TodayCard(
        children: [_EmptyLine(text: 'ไม่มีนัดหมายวันนี้')],
      );
    }

    return _TodayCard(
      children: [
        for (final item in events)
          _EventRow(
            key: ValueKey(item.event.id),
            item: item,
            isNext: next?.item.event.id == item.event.id,
            project: projectLook(projects, item.event.projectId),
          ),
      ],
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({
    required this.item,
    required this.isNext,
    required this.project,
    super.key,
  });

  final TodayEvent item;
  final bool isNext;
  final ({PaletteColor color, String name}) project;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final event = item.event;
    final leaveAt = item.leaveAt;
    final metaStyle = text.labelSmall!.copyWith(color: t.ink2);

    return Semantics(
      button: true,
      child: InkWell(
        onTap: () => unawaited(openEventSheet(context, event: event)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 11, 14, 11),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  // วัดจากข้อความจริง ตัวเลขเวลาจะได้ไม่หักลงบรรทัดใหม่
                  width: singleLineWidth(context, '00:00', text.labelMedium!),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatDayTime(event.start),
                        style: text.labelMedium!.copyWith(
                          color: item.past ? t.ink2 : t.ink,
                        ),
                      ),
                      Text(
                        formatDayTime(event.end),
                        style: text.labelSmall!.copyWith(color: t.ink2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 3,
                  decoration: BoxDecoration(
                    color: item.past ? t.line : project.color.hex,
                    borderRadius: BorderRadius.circular(radiusChip),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyMedium!.copyWith(
                          color: item.past ? t.ink2 : null,
                        ),
                      ),
                      const SizedBox(height: 3),
                      // แยกเป็นชิ้นให้ขึ้นบรรทัดใหม่ทีละชิ้น จอแคบจะได้ไม่ตัด
                      // ข้อความทิ้งหรือหักคำไทยกลางคำ
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // ไอคอนไม่ได้แทนคำ ประเภทถูกอ่านจากข้อความข้างกัน
                              Icon(event.kind.icon, size: 13, color: t.ink2),
                              const SizedBox(width: 4),
                              Text(event.kind.label, style: metaStyle),
                            ],
                          ),
                          if (leaveAt != null)
                            Text(
                              'ออก ${formatDayTime(leaveAt)}',
                              style: metaStyle,
                            ),
                          Text(project.name, style: metaStyle),
                          if (isNext || item.past)
                            _Chip(
                              label: isNext ? 'ถัดไป' : 'จบแล้ว',
                              background: isNext
                                  ? t.statusActiveBg
                                  : t.statusNoneBg,
                              foreground: isNext
                                  ? t.statusActiveFg
                                  : t.statusNoneFg,
                            ),
                        ],
                      ),
                      if (item.conflictWith case final other?) ...[
                        const SizedBox(height: 5),
                        _ConflictLine(title: other.title),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// บริการที่ใกล้ตัดเงิน พร้อมยอดตัดเงินเดือนนี้ท้ายการ์ด
class TodayChargeList extends StatelessWidget {
  const TodayChargeList({
    required this.charges,
    required this.chargedThisMonth,
    required this.onMore,
    super.key,
  });

  final TodayList<UpcomingSubscriptionCharge> charges;
  final double chargedThisMonth;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;

    return _TodayCard(
      children: [
        for (final charge in charges.items)
          _ChargeRow(key: ValueKey(charge.subscription.id), charge: charge),
        if (charges.more > 0) _MoreLine(count: charges.more, onTap: onMore),
        Container(
          color: Color.alphaBlend(t.surfaceOf(subAccent), t.surface),
          padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
          child: Semantics(
            container: true,
            label: 'ยอดตัดเงินเดือนนี้ ${formatBaht(chargedThisMonth)}',
            child: ExcludeSemantics(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'ยอดตัดเงินเดือนนี้',
                      style: text.labelMedium!.copyWith(color: t.subSummaryInk),
                    ),
                  ),
                  Text(
                    formatBaht(chargedThisMonth),
                    style: text.bodyLarge!.copyWith(color: t.subSummaryInk),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ChargeRow extends StatelessWidget {
  const _ChargeRow({required this.charge, super.key});

  final UpcomingSubscriptionCharge charge;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final subscription = charge.subscription;
    final color = categoryColorOf(subscription.category);
    // ตัดตามตัวที่ตาเห็น ไม่ใช่ UTF-16 เหมือน SubscriptionCard
    final initial = subscription.name.characters.first.toUpperCase();

    return Semantics(
      button: true,
      child: InkWell(
        onTap: () => unawaited(
          openSubscriptionSheet(context, subscription: subscription),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 11, 14, 11),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: t.surfaceOf(color),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  initial,
                  style: text.bodyLarge!.copyWith(color: t.inkOf(color)),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subscription.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium,
                    ),
                    Text(
                      subscription.billingCycle.label,
                      style: text.labelSmall!.copyWith(color: t.ink2),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(formatBaht(subscription.price), style: text.bodyLarge),
                  const SizedBox(height: 3),
                  BillingCountdownChip(days: charge.days),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// กรอบการ์ดของ Today — กรอบเดียวกับกลุ่มของ Space แถวข้างในคั่นด้วยเส้นบาง
class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radiusCard),
          boxShadow: t.shadowCard,
        ),
        child: Material(
          color: t.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusCard),
            side: BorderSide(color: t.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, child) in children.indexed) ...[
                if (index > 0)
                  Divider(height: 1, thickness: 1, color: t.lineSoft),
                child,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radiusStatusChip),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall!.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _IconLine extends StatelessWidget {
  const _IconLine({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 15, color: color),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: Theme.of(
              context,
            ).textTheme.labelMedium!.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

/// บอกด้วยไอคอนและข้อความว่าชนกับนัดไหน ไม่ใช่สื่อด้วยสีอย่างเดียว
class _ConflictLine extends StatelessWidget {
  const _ConflictLine({required this.title, this.color});

  final String title;

  /// ไม่ส่ง = สีเตือนของธีม ใช้กับพื้นการ์ดปกติ
  final Color? color;

  @override
  Widget build(BuildContext context) => _IconLine(
    icon: Icons.warning_amber_rounded,
    color: color ?? context.tokens.statusOverdueFg,
    text: 'ชนกับ "$title"',
  );
}

class _EmptyLine extends StatelessWidget {
  const _EmptyLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium!.copyWith(color: context.tokens.ink2),
      ),
    );
  }
}

class _MoreLine extends StatelessWidget {
  const _MoreLine({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      button: true,
      child: InkWell(
        onTap: () {
          hapticSelect(context);
          onTap();
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'อีก $count รายการ',
                    style: Theme.of(
                      context,
                    ).textTheme.labelMedium!.copyWith(color: t.ink2),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 18, color: t.ink2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
