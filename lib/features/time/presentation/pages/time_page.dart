import 'dart:async';

import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/empty_state.dart';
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
import 'package:chronoshifts/features/time/presentation/widgets/time_view_toggle.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

/// Lens Time — ไทม์ไลน์ (ticket 07) และมุมมองรายวัน (ticket 08)
class TimePage extends StatefulWidget {
  const TimePage({super.key, this.todayProvider});

  /// ทางให้เทสต์ตรึง "วันนี้" ได้ เหมือน `SpacePage`
  ///
  /// ของจริงอ่านนาฬิกาทุกครั้งที่วาดจอ ไม่เคย cache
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

    if (projectsState is! ProjectsLoaded || tasksState is! TasksLoaded) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        TimeViewToggle(
          current: view,
          onSelect: (value) {
            if (value == TimeView.today) {
              context.read<DayCubit>().selectDate(_today);
            }
            context.read<TimeViewCubit>().select(value);
          },
        ),
        Expanded(
          child: switch (view) {
            TimeView.gantt => _gantt(
              projectsState.projects,
              tasksState.tasks,
            ),
            TimeView.today => _day(
              projectsState.projects,
              tasksState.tasks,
              DayViewSection.tasks,
            ),
            TimeView.agenda => _day(
              projectsState.projects,
              tasksState.tasks,
              DayViewSection.events,
            ),
          },
        ),
      ],
    );
  }

  DateTime get _today => widget.todayProvider?.call() ?? today();

  Widget _gantt(List<Project> projects, List<Task> tasks) {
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
      today: _today,
      onOpenProject: (project) => _openInSpace(project.id),
      onOpenTask: (task) => _openInSpace(task.projectId),
    );
  }

  Widget _day(
    List<Project> projects,
    List<Task> tasks,
    DayViewSection section,
  ) {
    final day = context.watch<DayCubit>();

    return DayView(
      projects: projects,
      tasks: tasks,
      events: day.state.events,
      section: section,
      date: day.state.date,
      today: _today,
      onShiftDate: day.shiftDate,
      onSelectDate: day.selectDate,
      onOpenTask: (task) => _openInSpace(task.projectId),
      onOpenEvent: (event) => unawaited(openEventSheet(context, event: event)),
      onAddEvent: () => unawaited(openEventSheet(context)),
      // ปุ่ม + ของแถบล่างสร้างนัดหมายเสมอ
      // มุมมองงานจึงต้องมีทางสร้างงานของตัวเอง
      onAddTask: () =>
          unawaited(openTaskSheet(context, defaultDate: day.state.date)),
      onJoinMeeting: (uri) => unawaited(_joinMeeting(uri)),
    );
  }

  /// ออกนอกแอปไปให้แอปประชุมจับลิงก์ ไม่ใช่เปิด webview ในแอป
  Future<void> _joinMeeting(Uri uri) async {
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Object {
      // บางแพลตฟอร์มโยนแทนการคืน false เมื่อไม่มีแอปรับลิงก์
      // ผลต่อผู้ใช้เหมือนกัน
    }
    if (opened || !mounted) return;

    showAppMessage(ScaffoldMessenger.of(context), 'เปิดลิงก์ประชุมไม่ได้');
  }
}
