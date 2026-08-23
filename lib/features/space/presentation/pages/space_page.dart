import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/empty_state.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/projects_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/tasks_cubit.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_sheet_launcher.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_tabs.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_card.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_sheet_launcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// กลุ่มหนึ่งกลุ่มในรายการ — กล่องเข้าคือกลุ่มที่ไม่มีโปรเจกต์
typedef TaskGroup = ({Project? project, List<Task> tasks});

/// จัดงานเข้ากลุ่มตามกติกาของดีไซน์
///
/// - กล่องเข้าปักบนสุด และโผล่เฉพาะตอนมีงานอยู่จริง
/// - โปรเจกต์ที่ไม่มีงานถูกซ่อนในมุมมอง "ทั้งหมด" ไม่งั้นรายการจะเต็มไปด้วย
///   หัวข้อว่าง ๆ แต่ถ้ากรองโปรเจกต์นั้นอยู่ต้องเห็น เพราะไม่งั้นจอจะว่างเปล่า
///   จนผู้ใช้นึกว่าตัวกรองพัง
List<TaskGroup> groupTasks({
  required List<Project> projects,
  required List<Task> tasks,
  required String? filterId,
}) {
  final groups = <TaskGroup>[];

  if (filterId == null) {
    final inbox = tasks.where((t) => t.projectId == null).toList();
    if (inbox.isNotEmpty) groups.add((project: null, tasks: inbox));
  }

  for (final project in projects) {
    if (filterId != null && filterId != project.id) continue;
    final list = tasks.where((t) => t.projectId == project.id).toList();
    if (list.isNotEmpty || filterId == project.id) {
      groups.add((project: project, tasks: list));
    }
  }

  return groups;
}

/// Lens Space — งานจัดกลุ่มตามโปรเจกต์
class SpacePage extends StatelessWidget {
  const SpacePage({super.key});

  @override
  Widget build(BuildContext context) {
    final projectsState = context.watch<ProjectsCubit>().state;
    final tasksState = context.watch<TasksCubit>().state;
    final filterId = context.watch<ProjectFilterCubit>().state;

    if (projectsState is! ProjectsLoaded || tasksState is! TasksLoaded) {
      return const SizedBox.shrink();
    }

    final groups = groupTasks(
      projects: projectsState.projects,
      tasks: tasksState.tasks,
      filterId: filterId,
    );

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
                  itemBuilder: (context, index) => _Group(group: groups[index]),
                ),
        ),
      ],
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.group});

  final TaskGroup group;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _GroupHeader(project: group.project),
          if (group.tasks.isEmpty)
            const _EmptyGroupBox()
          else
            for (final task in group.tasks)
              TaskCard(
                task: task,
                onTap: () => openTaskSheet(context, task: task),
              ),
        ],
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
                child: Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Icon(Icons.edit_outlined, size: 18, color: t.ink3),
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
