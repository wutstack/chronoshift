import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/empty_state.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/domain/task_grouping.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/projects_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/tasks_cubit.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_sheet_launcher.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_tabs.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_card.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_sheet_launcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Lens Space — งานจัดกลุ่มตามโปรเจกต์
class SpacePage extends StatefulWidget {
  const SpacePage({super.key, this.todayProvider});

  final DateTime Function()? todayProvider;

  @override
  State<SpacePage> createState() => _SpacePageState();
}

class _SpacePageState extends State<SpacePage> with WidgetsBindingObserver {
  /// key ของกลุ่มที่ผู้ใช้กางแถบ "เสร็จแล้ว N รายการ" ไว้
  ///
  /// อยู่ที่หน้าไม่ใช่ในกลุ่ม เพราะ `ListView.builder` สร้าง/ทิ้ง widget ของกลุ่ม
  /// ตามการเลื่อนจอ ถ้าเก็บไว้ในกลุ่มแถบจะหุบเองตอนเลื่อนกลับมา
  final _expandedGroups = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) setState(() {});
  }

  /// กาง/หุบแถบงานที่เสร็จแล้วของกลุ่มหนึ่ง — คนละเรื่องกับการติ๊กงานเสร็จ
  /// ซึ่งเป็นหน้าที่ของ `TasksCubit.toggleDone`
  void _toggleDoneSection(String key) => setState(() {
    if (!_expandedGroups.remove(key)) _expandedGroups.add(key);
  });

  @override
  Widget build(BuildContext context) {
    final projectsState = context.watch<ProjectsCubit>().state;
    final tasksState = context.watch<TasksCubit>().state;
    final selectedFilterId = context.watch<ProjectFilterCubit>().state;

    if (projectsState is! ProjectsLoaded || tasksState is! TasksLoaded) {
      return const SizedBox.shrink();
    }

    // Project filters are local UI state and may outlive an auth owner switch.
    // A project id from User A must not hide Guest/User B's whole dataset.
    // Keep the selection so it can become active again when A returns, but
    // treat it as "ทั้งหมด" whenever that project is not in this dataset.
    final filterId =
        selectedFilterId != null &&
            projectsState.projects.any(
              (project) => project.id == selectedFilterId,
            )
        ? selectedFilterId
        : null;

    final groups = groupTasks(
      projects: projectsState.projects,
      tasks: tasksState.tasks,
      filterId: filterId,
    );
    final currentDate = widget.todayProvider?.call() ?? today();

    return Column(
      children: [
        ProjectTabs(
          projects: projectsState.projects,
          selectedId: filterId,
          onSelect: (id) => id == null
              ? context.read<ProjectFilterCubit>().selectAll()
              : context.read<ProjectFilterCubit>().select(id),
        ),
        Expanded(
          child: groups.isEmpty
              ? const EmptyState(
                  icon: Icons.inbox_outlined,
                  title: 'ยังไม่มีงาน',
                  message: 'แตะปุ่ม + ด้านล่างเพื่อเพิ่มงานแรกของคุณ',
                  accent: spaceAccent,
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 132),
                  itemCount: groups.length,
                  itemBuilder: (context, index) {
                    final group = groups[index];
                    return _Group(
                      group: group,
                      today: currentDate,
                      doneExpanded: _expandedGroups.contains(group.key),
                      onToggleDoneSection: () => _toggleDoneSection(group.key),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({
    required this.group,
    required this.today,
    required this.doneExpanded,
    required this.onToggleDoneSection,
  });

  final TaskGroup group;
  final DateTime today;
  final bool doneExpanded;
  final VoidCallback onToggleDoneSection;

  @override
  Widget build(BuildContext context) {
    final done = group.done;

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _GroupHeader(project: group.project),
          if (group.tasks.isEmpty) const _EmptyGroupBox(),
          for (final task in group.undone) _card(context, task),
          // งานที่เสร็จแล้วถูกยุบไว้ รายการหลักจะได้เหลือแต่สิ่งที่ยังต้องทำ
          if (done.isNotEmpty) ...[
            _DoneBar(
              count: done.length,
              expanded: doneExpanded,
              onTap: onToggleDoneSection,
            ),
            if (doneExpanded)
              for (final task in done) _card(context, task),
          ],
        ],
      ),
    );
  }

  Widget _card(BuildContext context, Task task) => TaskCard(
    task: task,
    today: today,
    onTap: () => openTaskSheet(context, task: task),
    onToggleDone: () => context.read<TasksCubit>().toggleDone(task),
  );
}

/// แถบ "เสร็จแล้ว N รายการ" ท้ายกลุ่ม กดเพื่อกาง/หุบ
class _DoneBar extends StatelessWidget {
  const _DoneBar({
    required this.count,
    required this.expanded,
    required this.onTap,
  });

  final int count;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      button: true,
      expanded: expanded,
      child: GestureDetector(
        onTap: () {
          hapticSelect(context);
          onTap();
        },
        child: MinTapTarget(
          alignment: Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            decoration: BoxDecoration(
              color: t.inset,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(
              children: [
                Icon(Icons.check_rounded, size: 13, color: spaceAccent.hex),
                const SizedBox(width: 8),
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
                    size: 18,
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

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.project});

  /// `null` = กล่องเข้า
  final Project? project;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final current = project;
    final range = current == null
        ? null
        : thaiRange(current.startDate, current.endDate);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          if (current == null)
            Icon(Icons.inbox_outlined, size: 16, color: inboxColor.hex)
          else
            ProjectDot(
              color: paletteColorOf(current.color),
              size: 11,
              ring: true,
            ),
          const SizedBox(width: 12),
          // ชื่อกินที่ว่างที่เหลือ แต่ตัดท้ายเมื่อยาวเกินจริงเท่านั้น
          // ถ้าใช้ Flexible คู่กับ Spacer ชื่อจะโดนหั่นครึ่งจอทั้งที่ยังว่าง
          Expanded(
            child: Row(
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
          ),
          if (range != null) ...[
            const SizedBox(width: 8),
            Text(range, style: text.labelSmall!.copyWith(color: t.ink3)),
          ],
          if (current != null)
            Semantics(
              button: true,
              label: 'แก้ไขโปรเจกต์ ${current.name}',
              child: GestureDetector(
                onTap: () => openProjectSheet(context, project: current),
                child: MinTapTarget(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Icon(Icons.edit_outlined, size: 18, color: t.ink3),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// กล่องเส้นประที่ขึ้นแทนรายการงาน เมื่อกรองโปรเจกต์ที่ยังไม่มีงาน
class _EmptyGroupBox extends StatelessWidget {
  const _EmptyGroupBox();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return CustomPaint(
      painter: _DashedBorderPainter(color: t.line),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        alignment: Alignment.centerLeft,
        child: Text(
          'ยังไม่มีงานในโปรเจกต์นี้ — กดปุ่ม + เพื่อเพิ่ม',
          style: Theme.of(
            context,
          ).textTheme.labelMedium!.copyWith(color: t.ink3),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(radiusCard),
        ),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (final metric in path.computeMetrics()) {
      var start = 0.0;
      while (start < metric.length) {
        final end = (start + 5).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(start, end), paint);
        start = end + 4;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color;
}
