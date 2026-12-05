import 'dart:async';

import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/domain/task_grouping.dart';
import 'package:chronoshifts/features/space/presentation/cubit/tasks_cubit.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_sheet_launcher.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_card.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_sheet_launcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// การ์ดหนึ่งใบต่อหนึ่งกลุ่ม: หัวกลุ่ม แล้วตามด้วยแถวงานที่คั่นด้วยเส้นบาง
///
/// งานทั้งกลุ่มอยู่ในกรอบเดียว ตาจะกวาดเป็นก้อนตามโปรเจกต์ได้ ถึงจะมีงาน
/// หลายสิบใบ จอก็ไม่กลายเป็นกองการ์ดที่แยกไม่ออกว่าใบไหนอยู่กลุ่มไหน
class TaskGroupCard extends StatelessWidget {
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
  final bool doneExpanded;
  final VoidCallback onToggleDoneSection;

  /// ซ่อนแถวงานเหลือแค่หัวกลุ่ม
  final bool collapsed;

  /// `null` = ยุบไม่ได้ เช่น ตอนกรองเหลือกลุ่มนี้กลุ่มเดียว
  final VoidCallback? onToggleCollapsed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final project = group.project;
    final color = project == null ? inboxColor : paletteColorOf(project.color);
    final undone = group.undone;
    final done = group.done;

    Widget row(Task task) => TaskCard(
      task: task,
      today: today,
      accent: color,
      onTap: () => openTaskSheet(context, task: task),
      onToggleDone: () => context.read<TasksCubit>().toggleDone(task),
    );

    // เส้นคั่นเริ่มตรงแนวชื่องาน ไม่ลากผ่านช่องติ๊ก
    final divider = Divider(
      height: 1,
      thickness: 1,
      color: t.lineSoft,
      indent: 56,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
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
              _GroupHeader(
                project: project,
                color: color,
                summary: summarizeTasks(group.tasks, today: today),
                collapsed: collapsed,
                onToggleCollapsed: onToggleCollapsed,
              ),
              AnimatedSize(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: collapsed
                    ? const SizedBox(width: double.infinity)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Divider(height: 1, thickness: 1, color: t.lineSoft),
                          if (group.tasks.isEmpty)
                            _EmptyGroup(
                              isInbox: project == null,
                              color: color,
                            ),
                          for (final (index, task) in undone.indexed) ...[
                            if (index > 0) divider,
                            row(task),
                          ],
                          // งานที่เสร็จแล้วถูกยุบไว้ รายการหลักจะได้เหลือแต่
                          // สิ่งที่ยังต้องทำ
                          if (done.isNotEmpty) ...[
                            if (undone.isNotEmpty)
                              Divider(
                                height: 1,
                                thickness: 1,
                                color: t.lineSoft,
                              ),
                            _DoneBar(
                              count: done.length,
                              color: color,
                              expanded: doneExpanded,
                              onTap: onToggleDoneSection,
                            ),
                            if (doneExpanded)
                              for (final task in done) ...[
                                divider,
                                row(task),
                              ],
                          ],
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

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({
    required this.project,
    required this.color,
    required this.summary,
    required this.collapsed,
    required this.onToggleCollapsed,
  });

  /// `null` = กล่องเข้า
  final Project? project;
  final PaletteColor color;
  final TaskSummary summary;
  final bool collapsed;
  final VoidCallback? onToggleCollapsed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final current = project;
    final toggle = onToggleCollapsed;
    final range = current == null
        ? null
        : thaiRange(current.startDate, current.endDate);

    final header = Padding(
      // ซ้าย 15 ให้กึ่งกลางวงความคืบหน้าตรงแนวเดียวกับช่องติ๊กของแถวงาน
      padding: const EdgeInsets.fromLTRB(15, 8, 4, 8),
      child: Row(
        children: [
          if (current == null)
            _InboxTile(color: color)
          else
            _ProgressRing(color: color, progress: summary.progress),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        current?.name ?? 'กล่องเข้า',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyLarge,
                      ),
                    ),
                    if (current == null) ...[
                      const SizedBox(width: 6),
                      Icon(Icons.push_pin_outlined, size: 13, color: t.ink3),
                    ],
                  ],
                ),
                if (summary.total > 0 || range != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: _GroupMeta(summary: summary, range: range),
                  ),
              ],
            ),
          ),
          if (current != null)
            Semantics(
              button: true,
              label: 'แก้ไขโปรเจกต์ ${current.name}',
              child: GestureDetector(
                onTap: () {
                  hapticSelect(context);
                  unawaited(openProjectSheet(context, project: current));
                },
                child: MinTapTarget(
                  child: Icon(Icons.edit_outlined, size: 18, color: t.ink3),
                ),
              ),
            ),
          if (toggle != null)
            SizedBox(
              width: 32,
              height: 48,
              child: AnimatedRotation(
                turns: collapsed ? -0.25 : 0,
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                child: Icon(
                  Icons.expand_more_rounded,
                  size: 20,
                  color: t.ink3,
                ),
              ),
            ),
        ],
      ),
    );

    if (toggle == null) return header;

    return Semantics(
      button: true,
      expanded: !collapsed,
      child: InkWell(
        onTap: () {
          hapticSelect(context);
          toggle();
        },
        highlightColor: t.inset,
        child: header,
      ),
    );
  }
}

/// บรรทัดย่อยใต้ชื่อ: งานที่เหลือ งานที่เลยกำหนด และช่วงวันที่ของโปรเจกต์
///
/// กลุ่มที่ยุบอยู่ยังเห็นบรรทัดนี้ จึงไม่พลาดงานเลยกำหนดที่ซ่อนอยู่ ใช้ [Wrap]
/// เพราะแต่ละส่วนต้องขึ้นบรรทัดใหม่ทั้งก้อน ถ้าเป็นข้อความต่อกันช่วงวันที่จะหัก
/// กลางคำหลังขีด ซึ่งช่องว่างแบบไม่ตัดบรรทัดกันไม่ได้
class _GroupMeta extends StatelessWidget {
  const _GroupMeta({required this.summary, required this.range});

  final TaskSummary summary;
  final String? range;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = Theme.of(
      context,
    ).textTheme.bodySmall!.copyWith(color: t.ink2);
    final range = this.range;

    return Wrap(
      spacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (summary.total > 0)
          Text(
            summary.remaining > 0
                ? 'เหลือ ${summary.remaining} งาน'
                : 'ทำครบ ${summary.total} งาน',
            style: style,
          ),
        if (summary.overdue > 0)
          // ย่อเหลือไอคอนเดียวกับชิปเลยกำหนด ให้ทั้งบรรทัดพอดีหนึ่งบรรทัด
          // แต่ screen reader ยังได้ยินคำเต็ม
          Semantics(
            label: 'เลยกำหนด ${summary.overdue}',
            excludeSemantics: true,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 13,
                  color: t.statusOverdueFg,
                ),
                const SizedBox(width: 3),
                Text(
                  '${summary.overdue}',
                  style: style.copyWith(color: t.statusOverdueFg),
                ),
              ],
            ),
          ),
        if (range != null) Text(range, style: style),
      ],
    );
  }
}

/// วงความคืบหน้าสีของโปรเจกต์ แทนจุดสีเฉย ๆ เห็นได้ทันทีว่ากลุ่มไหนใกล้เสร็จ
class _ProgressRing extends StatelessWidget {
  const _ProgressRing({required this.color, required this.progress});

  final PaletteColor color;
  final double progress;

  static const _size = 30.0;

  @override
  Widget build(BuildContext context) {
    // สีสดบางสี (เขียวมะนาว เหลือง) ต่ำกว่า 3:1 บนพื้นขาว ใช้เฉดที่อ่านออก
    final ink = context.tokens.inkOf(color);
    return SizedBox.square(
      dimension: _size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: progress),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => CircularProgressIndicator(
          value: value,
          strokeWidth: 4,
          strokeCap: StrokeCap.round,
          color: ink,
          // เข้มกว่าพื้นอ่อนปกติ วงที่ 0% ต้องยังเห็นว่าเป็นสีของโปรเจกต์
          backgroundColor: ink.withValues(alpha: 0.24),
        ),
      ),
    );
  }
}

class _InboxTile extends StatelessWidget {
  const _InboxTile({required this.color});

  final PaletteColor color;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: t.surfaceOf(color),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(Icons.inbox_outlined, size: 17, color: t.inkOf(color)),
    );
  }
}

/// แถบ "เสร็จแล้ว N รายการ" ท้ายกลุ่ม กดเพื่อกาง/หุบ
class _DoneBar extends StatelessWidget {
  const _DoneBar({
    required this.count,
    required this.color,
    required this.expanded,
    required this.onTap,
  });

  final int count;
  final PaletteColor color;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      button: true,
      expanded: expanded,
      child: InkWell(
        onTap: () {
          hapticSelect(context);
          onTap();
        },
        highlightColor: t.inset,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(21, 8, 12, 8),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: 18,
                  color: t.inkOf(color),
                ),
                const SizedBox(width: 17),
                Expanded(
                  child: Text(
                    'เสร็จแล้ว $count รายการ',
                    style: Theme.of(
                      context,
                    ).textTheme.labelMedium!.copyWith(color: t.ink2),
                  ),
                ),
                AnimatedRotation(
                  turns: expanded ? 0.25 : 0,
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: t.ink3,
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

/// เนื้อการ์ดเมื่อกรองกลุ่มที่ยังไม่มีงาน
class _EmptyGroup extends StatelessWidget {
  const _EmptyGroup({required this.isInbox, required this.color});

  final bool isInbox;
  final PaletteColor color;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final where = isInbox ? 'กล่องเข้า' : 'โปรเจกต์นี้';

    return Padding(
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
    );
  }
}
