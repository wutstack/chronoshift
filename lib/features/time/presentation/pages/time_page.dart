import 'dart:async';

import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/empty_state.dart';
import 'package:chronoshifts/core/widgets/page_enter.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/projects_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/tasks_cubit.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_sheet_launcher.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_sheet_launcher.dart';
import 'package:chronoshifts/features/time/presentation/cubit/day_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/time_view_cubit.dart';
import 'package:chronoshifts/features/time/presentation/widgets/day_view.dart';
import 'package:chronoshifts/features/time/presentation/widgets/event_sheet_launcher.dart';
import 'package:chronoshifts/features/time/presentation/widgets/gantt_view.dart';
import 'package:chronoshifts/features/time/presentation/widgets/join_meeting.dart';
import 'package:chronoshifts/features/time/presentation/widgets/time_view_toggle.dart';
import 'package:chronoshifts/features/today/presentation/cubit/today_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Lens Time — ตัวสลับมุมมองอยู่แถวของตัวเองใต้หัวจอ แล้วตามด้วยเนื้อของ
/// มุมมองนั้น หัวข้อใหญ่อยู่ในเนื้อของแต่ละมุมมอง ไม่ใช่บนหัวจอของ shell
/// เพราะวันนี้/นัดหมายใช้วันที่เป็นหัวข้อ (pop-bento ticket 06)
class TimePage extends StatefulWidget {
  const TimePage({super.key, this.todayProvider});

  /// ทางให้เทสต์ตรึง "ตอนนี้" ได้ เหมือน `SpacePage`
  ///
  /// ของจริงอ่านนาฬิกาของ Today ซึ่งเดินทุกนาทีและอ่านใหม่ตอนแอปกลับมา
  /// ไม่เคย cache
  final DateTime Function()? todayProvider;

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
  void _openInSpace(String? projectId) {
    final filter = context.read<ProjectFilterCubit>();
    // งานในกล่องเข้าไม่มีโปรเจกต์ให้กรอง เปิด "ทั้งหมด" ที่มีกล่องเข้าอยู่ด้วย
    projectId == null ? filter.selectAll() : filter.select(projectId);
    StatefulNavigationShell.of(context).goBranch(Lens.space.index);
  }

  @override
  Widget build(BuildContext context) {
    final projectsState = context.watch<ProjectsCubit>().state;
    final tasksState = context.watch<TasksCubit>().state;
    final view = context.watch<TimeViewCubit>().state;
    final now =
        widget.todayProvider?.call() ?? context.watch<TodayCubit>().state.now;

    if (projectsState is! ProjectsLoaded || tasksState is! TasksLoaded) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        TimeViewToggle(
          current: view,
          onSelect: (value) {
            if (value == TimeView.today) {
              context.read<DayCubit>().selectDate(dateOnly(now));
            }
            context.read<TimeViewCubit>().select(value);
          },
        ),
        Expanded(
          child: PageEnter(
            trigger: view,
            child: switch (view) {
              TimeView.gantt => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _ViewTitle(Lens.time),
                  Expanded(
                    child: _gantt(
                      projectsState.projects,
                      tasksState.tasks,
                      dateOnly(now),
                    ),
                  ),
                ],
              ),
              TimeView.today => _day(
                projectsState.projects,
                tasksState.tasks,
                DayViewSection.tasks,
                now,
              ),
              TimeView.agenda => _day(
                projectsState.projects,
                tasksState.tasks,
                DayViewSection.events,
                now,
              ),
            },
          ),
        ),
      ],
    );
  }

  Widget _gantt(List<Project> projects, List<Task> tasks, DateTime today) {
    final dated = tasks.any((t) => t.startDate != null || t.endDate != null);
    if (projects.isEmpty && !dated) {
      return EmptyState(
        icon: Icons.view_timeline_outlined,
        title: 'ยังไม่มีอะไรในตาราง',
        message: 'สร้างโปรเจกต์ หรือใส่วันที่ให้งานสักใบ แล้วมาดูที่นี่',
        accent: timeAccent,
        action: EmptyStateAction(
          label: 'สร้างโปรเจกต์',
          onPressed: () => unawaited(openProjectSheet(context)),
        ),
      );
    }

    return GanttView(
      projects: projects,
      tasks: tasks,
      today: today,
      onOpenProject: (project) => _openInSpace(project.id),
      onOpenTask: (task) => _openInSpace(task.projectId),
    );
  }

  Widget _day(
    List<Project> projects,
    List<Task> tasks,
    DayViewSection section,
    DateTime now,
  ) {
    final day = context.watch<DayCubit>();

    return DayView(
      // มุมมองละรายการ สลับมุมมองแล้วเริ่มที่หัวข้อ ไม่ค้างตำแหน่งที่เลื่อน
      // ตารางนัดลงไปไว้ ซึ่งทำให้หัวข้อของมุมมองใหม่โผล่มาครึ่งเดียว
      key: ValueKey(section),
      projects: projects,
      tasks: tasks,
      events: day.state.events,
      weekEvents: day.state.weekEvents,
      section: section,
      date: day.state.date,
      now: now,
      onShiftDate: day.shiftDate,
      onSelectDate: day.selectDate,
      onOpenTask: (task) => _openInSpace(task.projectId),
      onOpenEvent: (event) => unawaited(openEventSheet(context, event: event)),
      onAddEvent: () => unawaited(openEventSheet(context)),
      // ปุ่ม + ของแถบล่างสร้างนัดหมายเสมอ
      // มุมมองงานจึงต้องมีทางสร้างงานของตัวเอง
      onAddTask: () =>
          unawaited(openTaskSheet(context, defaultDate: day.state.date)),
      onJoinMeeting: (uri) => unawaited(joinMeeting(context, uri)),
    );
  }
}

/// หัวข้อใหญ่ของมุมมองที่ไม่มีวันที่เป็นหัวข้อ (ไทม์ไลน์)
class _ViewTitle extends StatelessWidget {
  const _ViewTitle(this.lens);

  final Lens lens;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Semantics(
          header: true,
          headingLevel: 1,
          child: Text(
            lens.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.headlineLarge,
          ),
        ),
      ),
    );
  }
}
