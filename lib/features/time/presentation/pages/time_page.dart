import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/empty_state.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/projects_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/tasks_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/time_view_cubit.dart';
import 'package:chronoshifts/features/time/presentation/widgets/gantt_view.dart';
import 'package:chronoshifts/features/time/presentation/widgets/time_view_toggle.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Lens Time — ไทม์ไลน์ (ticket 07) และมุมมองรายวัน (ticket 08)
class TimePage extends StatefulWidget {
  const TimePage({super.key});

  @override
  State<TimePage> createState() => _TimePageState();
}

class _TimePageState extends State<TimePage> with WidgetsBindingObserver {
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
    // แอปถูกเปิดค้างข้ามคืนได้ กลับมาแล้วเส้น "วันนี้" ต้องขยับตาม
    if (state == AppLifecycleState.resumed && mounted) setState(() {});
  }

  /// แตะชื่อโปรเจกต์ = สลับสาขาของ shell แล้วสั่งตัวกรองของ Space
  ///
  /// ไม่ยัดค่าผ่าน route extra และไม่สร้าง state ชุดใหม่ เพราะ Space ต้องคง
  /// สถานะเดิมของมันไว้ (แถบที่กางอยู่ ตำแหน่งที่เลื่อนค้าง)
  void _openInSpace(Project project) {
    context.read<ProjectFilterCubit>().select(project.id);
    StatefulNavigationShell.of(context).goBranch(Lens.space.index);
  }

  @override
  Widget build(BuildContext context) {
    final projectsState = context.watch<ProjectsCubit>().state;
    final tasksState = context.watch<TasksCubit>().state;
    final view = context.watch<TimeViewCubit>().state;

    if (projectsState is! ProjectsLoaded || tasksState is! TasksLoaded) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        TimeViewToggle(
          current: view,
          onSelect: (value) => context.read<TimeViewCubit>().select(value),
        ),
        Expanded(
          child: switch (view) {
            TimeView.gantt => _gantt(
              projectsState.projects,
              tasksState.tasks,
            ),
            // ticket 08 จะมาเสียบมุมมองรายวันตรงนี้
            TimeView.day => const EmptyState(
              icon: Icons.event_note_outlined,
              title: 'มุมมองรายวันยังไม่พร้อม',
              message: 'ticket 08 จะเพิ่มตารางนัดหมายรายชั่วโมงที่นี่',
              accent: timeAccent,
            ),
          },
        ),
      ],
    );
  }

  Widget _gantt(List<Project> projects, List<Task> tasks) {
    final dated = tasks.any((t) => t.startDate != null || t.endDate != null);
    if (projects.isEmpty && !dated) {
      return const EmptyState(
        icon: Icons.view_timeline_outlined,
        title: 'ยังไม่มีอะไรในตาราง',
        message: 'สร้างโปรเจกต์ หรือใส่วันที่ให้งานสักใบ แล้วมาดูที่นี่',
        accent: timeAccent,
      );
    }

    return GanttView(
      projects: projects,
      tasks: tasks,
      today: today(),
      onOpenProject: _openInSpace,
    );
  }
}
