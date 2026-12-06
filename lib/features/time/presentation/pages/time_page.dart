import 'dart:async';

import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/empty_state.dart';
import 'package:chronoshifts/core/widgets/lens_entrance.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/sub_visibility_cubit.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/projects_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/tasks_cubit.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_sheet_launcher.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_sheet_launcher.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/presentation/cubit/subscriptions_cubit.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_sheet_launcher.dart';
import 'package:chronoshifts/features/time/presentation/cubit/calendar_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/day_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/time_view_cubit.dart';
import 'package:chronoshifts/features/time/presentation/widgets/calendar_view.dart';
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

    final loaded =
        projectsState is ProjectsLoaded && tasksState is TasksLoaded;

    // ทุกครั้งที่เข้า Time หรือสลับมุมมอง เนื้อหาของมุมมองไล่ขึ้นจากบนลงล่าง
    // และตัวเลขนับขึ้น ตัวสลับมุมมองอยู่นิ่ง เพราะเป็นสิ่งที่ผู้ใช้เพิ่งแตะ
    return LensEntrance(
      ready: loaded,
      replay: view,
      child: loaded
          ? _content(context, projectsState, tasksState, view, now)
          : const SizedBox.shrink(),
    );
  }

  Widget _content(
    BuildContext context,
    ProjectsLoaded projectsState,
    TasksLoaded tasksState,
    TimeView view,
    DateTime now,
  ) {
    return Column(
      children: [
        TimeViewToggle(
          current: view,
          onSelect: (value) {
            final day = context.read<DayCubit>();
            if (value == TimeView.today) day.selectDate(dateOnly(now));
            // เปิดเดือนของวันที่ที่เลือกก่อนสลับ เฟรมแรกจะได้ไม่เป็นเดือนที่
            // เปิดค้างไว้ครั้งก่อน
            if (value == TimeView.calendar) {
              context.read<CalendarCubit>().show(day.state.date);
            }
            context.read<TimeViewCubit>().select(value);
          },
        ),
        Expanded(
          child: KeyedSubtree(
            key: ValueKey(view),
            child: switch (view) {
              TimeView.gantt => _gantt(
                projectsState.projects,
                tasksState.tasks,
                dateOnly(now),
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
              TimeView.calendar => _calendar(
                projectsState.projects,
                tasksState.tasks,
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
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const EntranceItem(index: 0, child: TimelineHeading()),
          Expanded(
            child: EntranceItem(
              index: 1,
              child: EmptyState(
                icon: Icons.view_timeline_outlined,
                title: 'ยังไม่มีอะไรในตาราง',
                message:
                    'สร้างโปรเจกต์ หรือใส่วันที่ให้งานสักใบ แล้วมาดูที่นี่',
                accent: timeAccent,
                action: EmptyStateAction(
                  label: 'สร้างโปรเจกต์',
                  onPressed: () => unawaited(openProjectSheet(context)),
                ),
              ),
            ),
          ),
        ],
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

  Widget _calendar(List<Project> projects, List<Task> tasks, DateTime now) {
    final day = context.watch<DayCubit>();
    final calendar = context.watch<CalendarCubit>();
    final hideSub = context.watch<SubVisibilityCubit>().state;
    final subscriptions = switch (context.watch<SubscriptionsCubit>().state) {
      SubscriptionsLoaded(:final subscriptions) => subscriptions,
      SubscriptionsLoading() => const <Subscription>[],
    };
    final date = day.state.date;

    return _FollowSelectedDate(
      child: CalendarView(
        month: calendar.state.month,
        monthEvents: calendar.state.events,
        date: date,
        // วันในเดือนที่เปิดอยู่ใช้นัดของทั้งเดือนที่มีอยู่แล้ว แตะวันในสัปดาห์
        // อื่นจะได้ไม่ต้องรอ DayCubit ฟังสัปดาห์ใหม่ แล้วรายการว่างไปแวบหนึ่ง
        dayEvents: calendar.state.covers(date)
            ? calendar.state.events
            : day.state.weekEvents,
        projects: projects,
        tasks: tasks,
        subscriptions: subscriptions,
        showCharges: !hideSub,
        now: now,
        onShiftMonth: calendar.shift,
        onSelectDate: day.selectDate,
        onOpenEvent: (event) =>
            unawaited(openEventSheet(context, event: event)),
        onOpenTask: (task) => unawaited(openTaskSheet(context, task: task)),
        onOpenSubscription: (subscription) => unawaited(
          openSubscriptionSheet(context, subscription: subscription),
        ),
      ),
    );
  }
}

/// ปฏิทินเปิดเดือนของวันที่ที่เลือกตอนเข้ามุมมองนี้ และตามไปเมื่อวันที่ที่
/// เลือกเปลี่ยนจากที่อื่น เช่น บันทึกนัดวันอื่น หรือข้ามเที่ยงคืน
///
/// ปุ่ม ‹ › เปลี่ยนแค่เดือนที่ดู ไม่เปลี่ยนวันที่ที่เลือก ซึ่งใช้ร่วมกับ
/// วันนี้/นัดหมาย
class _FollowSelectedDate extends StatefulWidget {
  const _FollowSelectedDate({required this.child});

  final Widget child;

  @override
  State<_FollowSelectedDate> createState() => _FollowSelectedDateState();
}

class _FollowSelectedDateState extends State<_FollowSelectedDate> {
  @override
  void initState() {
    super.initState();
    // ตัวสลับมุมมองสั่งไว้แล้วในเคสปกติ ตรงนี้กันเคสที่มุมมองปฏิทินถูกวาด
    // ขึ้นมาใหม่โดยไม่ผ่านตัวสลับ หลังเฟรมแรกเพราะ emit ระหว่าง build ไม่ได้
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CalendarCubit>().show(context.read<DayCubit>().state.date);
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<DayCubit, DayState>(
      listenWhen: (previous, current) => previous.date != current.date,
      listener: (context, state) =>
          context.read<CalendarCubit>().show(state.date),
      child: widget.child,
    );
  }
}
