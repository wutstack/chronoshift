import 'dart:async';

import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/collapsing_row.dart';
import 'package:chronoshifts/core/widgets/lens_entrance.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/motion_size.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/domain/task_grouping.dart';
import 'package:chronoshifts/features/space/presentation/cubit/tasks_cubit.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_sheet_launcher.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_card.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_sheet_launcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// การ์ดหนึ่งใบต่อหนึ่งโปรเจกต์ (หรือกล่องเข้า): หัวการ์ด แถวงานที่ยังต้องทำ
/// แล้วปิดท้ายด้วยแถบ "เสร็จแล้ว N งานใน …" ของกลุ่มนั้นเอง
///
/// งานทั้งกลุ่มอยู่ในกรอบเดียว ตาจะกวาดเป็นก้อนตามโปรเจกต์ได้ และงานที่เสร็จ
/// ก็อยู่ในการ์ดของมัน ไม่ลอยแยกจนไม่รู้ว่าเป็นของโปรเจกต์ไหน
///
/// งานที่ติ๊กจากการ์ดนี้ไม่หายวับ: ช่องติ๊กเด้ง ค้างให้เห็น
/// [motionCollapseHold] แล้วแถวยุบ [motionCollapse] ที่ตำแหน่งเดิม
/// กติกาเดียวกับ Today งานที่ออกจากรายการด้วยเหตุอื่นหายทันที
class TaskGroupCard extends StatefulWidget {
  const TaskGroupCard({
    required this.group,
    required this.today,
    required this.doneExpanded,
    required this.onToggleDoneSection,
    this.collapsed = false,
    this.onToggleCollapsed,
    super.key,
  });

  final TaskGroup group;
  final DateTime today;

  /// กางงานที่เสร็จแล้วอยู่ไหม — เก็บที่หน้า ไม่ใช่ที่การ์ด เพราะการ์ดถูกทิ้ง
  /// ตอนเลื่อนออกนอกจอ
  final bool doneExpanded;
  final VoidCallback onToggleDoneSection;

  /// ซ่อนแถวงานเหลือแค่หัวการ์ด
  final bool collapsed;

  /// `null` = ยุบไม่ได้ เช่น ตอนกรองเหลือกลุ่มนี้กลุ่มเดียว
  final VoidCallback? onToggleCollapsed;

  @override
  State<TaskGroupCard> createState() => _TaskGroupCardState();
}

class _TaskGroupCardState extends State<TaskGroupCard>
    with TickerProviderStateMixin {
  /// งานที่ผู้ใช้เพิ่งติ๊กจากการ์ดนี้ และยังรอให้หลุดจากรายการ
  final _ticked = <String>{};

  /// งานที่ติ๊กแล้วหลุดจากรายการแล้ว กำลังค้างหรือยุบอยู่ที่ตำแหน่งเดิม
  final _leaving = <String, LeavingRow<Task>>{};

  @override
  void didUpdateWidget(TaskGroupCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final undone = {for (final task in widget.group.undone) task.id};

    // กลับมาอยู่ในรายการ เช่น ยกเลิกติ๊กจาก Today ระหว่างกำลังยุบ
    for (final id in _leaving.keys.where(undone.contains).toList()) {
      _leaving.remove(id)!.dispose();
    }

    // ลดการเคลื่อนไหว: ไม่มีแถวค้าง งานย้ายไปอยู่ใต้แถบเสร็จแล้วทันที
    final collapse = context.motion(motionCollapse);
    final hold = context.motion(motionCollapseHold);
    final done = {for (final task in widget.group.done) task.id: task};
    for (final (index, task) in oldWidget.group.undone.indexed) {
      if (undone.contains(task.id) || !_ticked.remove(task.id)) continue;
      final finished = done[task.id];
      // หายไปเพราะถูกลบหรือย้ายโปรเจกต์ ไม่ใช่เพราะเสร็จ
      if (finished == null || collapse == Duration.zero) continue;
      final leaving = _leaving[task.id] = LeavingRow(
        item: finished,
        index: index,
        vsync: this,
        hold: hold,
        collapse: collapse,
      );
      unawaited(
        leaving.controller.forward().whenComplete(() => _finish(task.id)),
      );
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

  void _toggle(Task task) {
    if (!task.done) _ticked.add(task.id);
    unawaited(context.read<TasksCubit>().toggleDone(task));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final group = widget.group;
    final project = group.project;
    final color = project == null ? inboxColor : paletteColorOf(project.color);
    Widget row(Task task, {LeavingRow<Task>? leaving}) => CollapsingRow(
      key: ValueKey(task.id),
      sizeFactor: leaving?.sizeFactor ?? CollapsingRow.shown,
      interactive: leaving == null,
      // เส้นคั่นอยู่ในแถว แถวที่ยุบหายจึงเอาเส้นของมันไปด้วย
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: t.lineSoft)),
        ),
        child: TaskCard(
          task: task,
          today: widget.today,
          accent: color,
          onTap: () => openTaskSheet(context, task: task),
          onToggleDone: () => _toggle(task),
        ),
      ),
    );

    final rows = [for (final task in group.undone) row(task)];
    final leaving = _leaving.values.toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    for (final item in leaving) {
      rows.insert(
        item.index.clamp(0, rows.length),
        row(item.item, leaving: item),
      );
    }

    final done = group.done;
    // งานที่ยังค้างอยู่ที่ตำแหน่งเดิมไม่ต้องขึ้นซ้ำในส่วนที่กางอยู่
    final doneRows = [
      for (final task in done)
        if (!_leaving.containsKey(task.id)) row(task),
    ];

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (group.tasks.isEmpty)
          _EmptyGroup(isInbox: project == null, color: color),
        ...rows,
        if (done.isNotEmpty) ...[
          _DoneBar(
            count: done.length,
            projectName: project?.name,
            expanded: widget.doneExpanded,
            onTap: widget.onToggleDoneSection,
          ),
          MotionSize(
            duration: motionPage,
            curve: curvePage,
            child: widget.doneExpanded
                ? Material(
                    color: t.cardBand,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: doneRows,
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ],
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radiusTile),
          boxShadow: t.shadowCard,
        ),
        child: Material(
          color: t.surface,
          borderRadius: BorderRadius.circular(radiusTile),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ProjectCardHeader(
                project: project,
                summary: summarizeTasks(group.tasks, today: widget.today),
                collapsed: widget.collapsed,
                onToggleCollapsed: widget.onToggleCollapsed,
              ),
              MotionSize(
                duration: motionPage,
                curve: curvePage,
                child: widget.collapsed
                    ? const SizedBox(width: double.infinity)
                    : body,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// หัวการ์ดโปรเจกต์: สี่เหลี่ยมสีโปรเจกต์ ชื่อ และจำนวนงานค้าง
///
/// เป็น heading ให้ screen reader กระโดดไปทีละโปรเจกต์ได้ ฟอร์มโปรเจกต์
/// ใช้ตัวเดียวกันนี้เป็นการ์ดตัวอย่าง (ticket 04) โดยไม่มีปุ่มแก้ไข
class ProjectCardHeader extends StatelessWidget {
  const ProjectCardHeader({
    required this.project,
    required this.summary,
    this.collapsed = false,
    this.onToggleCollapsed,
    this.editable = true,
    super.key,
  });

  /// `null` = กล่องเข้า
  final Project? project;
  final TaskSummary summary;
  final bool collapsed;

  /// `null` = ยุบไม่ได้
  final VoidCallback? onToggleCollapsed;

  /// มีปุ่มดินสอแก้โปรเจกต์ไหม การ์ดตัวอย่างในฟอร์มโปรเจกต์ไม่มี
  final bool editable;

  /// ชื่อโปรเจกต์ต้องเหลือกว้างอย่างน้อยเท่านี้ (ขยายตามตัวอักษร) จำนวนงาน
  /// ถึงวางข้างชื่อได้ ไม่งั้นจำนวนลงไปอยู่บรรทัดย่อยใต้ชื่อ
  static const _minNameWidth = 120.0;
  static const _swatchSize = 28.0;
  static const _swatchGap = 12.0;
  static const _chevronWidth = 36.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final current = project;
    final toggle = onToggleCollapsed;
    final color = current == null ? inboxColor : paletteColorOf(current.color);
    final name = current?.name ?? inboxColor.name;
    final range = current == null
        ? null
        : thaiRange(current.startDate, current.endDate);

    final (count, countLabel) = summary.total == 0
        ? (null, null)
        : summary.remaining > 0
        ? ('${summary.remaining} งาน', 'ค้าง ${summary.remaining} งาน')
        : ('ทำครบแล้ว', 'ทำครบ ${summary.total} งาน');
    final countStyle = text.labelLarge!.copyWith(
      color: t.ink2,
      fontWeight: FontWeight.w600,
    );
    final metaStyle = text.bodySmall!.copyWith(color: t.ink2);
    final canEdit = current != null && editable;
    final trailing =
        (canEdit ? 48.0 : 0.0) + (toggle == null ? 0.0 : _chevronWidth);

    final header = Padding(
      padding: EdgeInsets.fromLTRB(16, 12, trailing > 0 ? 4 : 16, 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final nameRoom =
              constraints.maxWidth -
              _swatchSize -
              _swatchGap -
              trailing -
              (count == null
                  ? 0
                  : singleLineWidth(context, count, countStyle) + 10);
          final countBeside =
              count != null && nameRoom >= scaledLength(context, _minNameWidth);
          final meta = [
            if (count != null && !countBeside)
              CountUpText(count, style: metaStyle),
            if (summary.overdue > 0) _OverdueCount(count: summary.overdue),
            if (range != null) Text(range, style: metaStyle),
          ];

          return Row(
            children: [
              _Swatch(color: color, isInbox: current == null),
              const SizedBox(width: _swatchGap),
              Expanded(
                child: ExcludeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.headlineSmall,
                      ),
                      // แต่ละส่วนขึ้นบรรทัดใหม่ทั้งก้อน ช่วงวันที่ไม่หัก
                      // กลางคำหลังขีด กลุ่มที่ยุบอยู่ยังเห็นงานเลยกำหนด
                      if (meta.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Wrap(
                            spacing: 10,
                            runSpacing: 2,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: meta,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (countBeside) ...[
                const SizedBox(width: 10),
                ExcludeSemantics(child: CountUpText(count, style: countStyle)),
              ],
              if (current != null && editable)
                _EditProjectButton(project: current),
              if (toggle != null)
                ExcludeSemantics(
                  child: SizedBox(
                    width: _chevronWidth,
                    height: 48,
                    child: AnimatedRotation(
                      turns: collapsed ? -0.25 : 0,
                      duration: context.motion(motionPage),
                      curve: curvePage,
                      child: Icon(
                        Icons.expand_more_rounded,
                        size: 22,
                        color: t.ink2,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );

    return Semantics(
      // Android ประกาศ heading จาก headingLevel เท่านั้น
      // (docs/troubleshooting/talkback-heading-not-announced.md)
      container: true,
      header: true,
      headingLevel: 2,
      label: [
        name,
        ?countLabel,
        if (summary.overdue > 0) 'เลยกำหนด ${summary.overdue}',
        ?range,
      ].join(' '),
      button: toggle == null ? null : true,
      expanded: toggle == null ? null : !collapsed,
      // Android 16 อ่านสถานะกาง/หุบจาก action expand/collapse คู่กับสถานะ
      onExpand: toggle == null || !collapsed ? null : () => _tap(context),
      onCollapse: toggle == null || collapsed ? null : () => _tap(context),
      child: toggle == null
          ? header
          : InkWell(
              onTap: () => _tap(context),
              highlightColor: t.inset,
              child: header,
            ),
    );
  }

  void _tap(BuildContext context) {
    hapticSelect(context);
    onToggleCollapsed?.call();
  }
}

/// สี่เหลี่ยมสีโปรเจกต์ กล่องเข้าเป็นพื้นเทาพร้อมไอคอน
/// ไม่ได้บอกด้วยสีอย่างเดียว
class _Swatch extends StatelessWidget {
  const _Swatch({required this.color, required this.isInbox});

  final PaletteColor color;
  final bool isInbox;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final border = isInbox ? null : t.swatchBorderOf(color);

    return Container(
      width: ProjectCardHeader._swatchSize,
      height: ProjectCardHeader._swatchSize,
      decoration: BoxDecoration(
        color: isInbox ? t.surfaceOf(color) : color.hex,
        border: border == null ? null : Border.all(color: border, width: 1.5),
        borderRadius: BorderRadius.circular(radiusCheckbox),
      ),
      child: isInbox
          ? Icon(Icons.inbox_outlined, size: 17, color: t.inkOf(color))
          : null,
    );
  }
}

/// งานเลยกำหนดในบรรทัดย่อยของหัวการ์ด ย่อเหลือไอคอนกับตัวเลข
/// คำเต็มอยู่ในป้ายของหัวการ์ดที่ screen reader อ่าน
class _OverdueCount extends StatelessWidget {
  const _OverdueCount({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.error_outline_rounded, size: 13, color: t.statusOverdueFg),
        const SizedBox(width: 3),
        CountUpText(
          '$count',
          style: Theme.of(
            context,
          ).textTheme.bodySmall!.copyWith(color: t.statusOverdueFg),
        ),
      ],
    );
  }
}

class _EditProjectButton extends StatelessWidget {
  const _EditProjectButton({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      // แยกเป็นปุ่มของตัวเอง ไม่รวมเข้ากับหัวการ์ดที่แตะแล้วยุบ
      container: true,
      button: true,
      label: 'แก้ไขโปรเจกต์ ${project.name}',
      child: GestureDetector(
        onTap: () {
          hapticSelect(context);
          unawaited(openProjectSheet(context, project: project));
        },
        child: MinTapTarget(
          child: Icon(
            Icons.edit_outlined,
            size: 18,
            color: context.tokens.ink2,
          ),
        ),
      ),
    );
  }
}

/// แถบ "เสร็จแล้ว N งานใน …" ท้ายการ์ด แตะเพื่อกาง/หุบงานที่เสร็จ
///
/// บอกชื่อโปรเจกต์ในตัว screen reader ที่กระโดดมาที่แถบนี้จึงรู้ว่าเป็นของ
/// โปรเจกต์ไหนโดยไม่ต้องย้อนไปฟังหัวการ์ด
class _DoneBar extends StatelessWidget {
  const _DoneBar({
    required this.count,
    required this.projectName,
    required this.expanded,
    required this.onTap,
  });

  final int count;

  /// `null` = กล่องเข้า
  final String? projectName;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final name = projectName;
    // สองก้อน ไม่พอบรรทัดเดียวให้ก้อนหลังขึ้นบรรทัดใหม่ทั้งก้อน ถ้าเป็นข้อความ
    // ต่อกัน "กล่องเข้า" จะถูกตัดเป็น "กล่อง/เข้า" บนจอ 320 ตัวอักษร 1.3 เท่า
    final pieces = [
      'เสร็จแล้ว $count งาน',
      if (name == null) 'ในกล่องเข้า' else 'ใน $name',
    ];
    final style = Theme.of(context).textTheme.labelLarge!.copyWith(
      color: t.ink2,
      fontWeight: FontWeight.w600,
    );

    void tap() {
      hapticSelect(context);
      onTap();
    }

    return Semantics(
      container: true,
      label: name == null
          ? 'เสร็จแล้ว $count งานในกล่องเข้า'
          : 'เสร็จแล้ว $count งานใน $name',
      button: true,
      expanded: expanded,
      // Android 16 อ่านสถานะกาง/หุบจาก action expand/collapse คู่กับสถานะ
      onExpand: expanded ? null : tap,
      onCollapse: expanded ? tap : null,
      child: Material(
        color: t.cardBand,
        child: InkWell(
          onTap: tap,
          highlightColor: t.inset,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: t.lineSoft)),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 14, 10),
                child: Row(
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: spaceAccent.hex,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Icon(
                        Icons.check_rounded,
                        size: 15,
                        color: t.inkOnAccent,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ExcludeSemantics(
                        // ไม่เว้นช่องระหว่างก้อน ช่องว่างของชื่อโปรเจกต์อยู่ใน
                        // ก้อนหลังแล้ว ("ใน ChronoShift") กล่องเข้าติดกัน
                        child: Wrap(
                          children: [
                            for (final piece in pieces)
                              Text(
                                piece,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: style,
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedRotation(
                      turns: expanded ? 0.5 : 0,
                      duration: context.motion(motionPage),
                      curve: curvePage,
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 22,
                        color: t.ink2,
                      ),
                    ),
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

/// เนื้อการ์ดเมื่อกรองกลุ่มที่ยังไม่มีงาน
class _EmptyGroup extends StatelessWidget {
  const _EmptyGroup({required this.isInbox, required this.color});

  final bool isInbox;
  final PaletteColor color;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final where = isInbox ? 'กล่องเข้า' : 'โปรเจกต์นี้';

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: t.lineSoft)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
        // ไม่พอวางแถวเดียวให้ปุ่มลงบรรทัดใหม่ ถ้าบีบข้อความจะหักกลางคำ
        child: SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'ยังไม่มีงานใน$where',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall!.copyWith(color: t.ink2),
              ),
              TextButton.icon(
                onPressed: () {
                  hapticSelect(context);
                  unawaited(openTaskSheet(context));
                },
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('เพิ่มงาน'),
                style: TextButton.styleFrom(foregroundColor: t.inkOf(color)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
