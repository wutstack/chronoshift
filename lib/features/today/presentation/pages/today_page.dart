import 'dart:async';

import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/widgets/empty_state.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/sub_visibility_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/projects_cubit.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_sheet_launcher.dart';
import 'package:chronoshifts/features/time/presentation/cubit/day_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/time_view_cubit.dart';
import 'package:chronoshifts/features/today/presentation/cubit/today_cubit.dart';
import 'package:chronoshifts/features/today/presentation/widgets/today_sections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Lens Today — ทุกอย่างของวันนี้ในหน้าเดียว และเป็นหน้าแรกหลัง splash
/// (ADR-0008)
///
/// กติกาว่าอะไรขึ้นอยู่ใน `buildTodayDigest` หน้านี้แค่วาดและพาไป Lens อื่น
class TodayPage extends StatefulWidget {
  const TodayPage({super.key});

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> with WidgetsBindingObserver {
  late final TodayCubit _today;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _today = context.read<TodayCubit>()..startTicking();
  }

  @override
  void dispose() {
    _today.stopTicking();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // ตัวจับเวลาอาจไม่เดินตอนแอปอยู่เบื้องหลัง กลับมาแล้วต้องอ่านนาฬิกาใหม่
    // ทันที ไม่งั้นนัดถัดไปหรือวันที่จะค้างจนถึงต้นนาทีถัดไป
    if (state == AppLifecycleState.resumed && mounted) _today.refresh();
  }

  void _goTo(Lens lens) =>
      StatefulNavigationShell.of(context).goBranch(lens.index);

  /// Space แบบ "ทั้งหมด" — งานใน Today มาจากทุกโปรเจกต์และกล่องเข้า
  void _openSpace() {
    context.read<ProjectFilterCubit>().selectAll();
    _goTo(Lens.space);
  }

  /// Time ที่มุมมองนัดหมายของวันนี้ ไม่ใช่วันที่มุมมองวันเปิดค้างไว้
  void _openTime(DateTime today) {
    context.read<DayCubit>().selectDate(today);
    context.read<TimeViewCubit>().select(TimeView.agenda);
    _goTo(Lens.time);
  }

  @override
  Widget build(BuildContext context) {
    final hideSub = context.watch<SubVisibilityCubit>().state;
    final digest = context.watch<TodayCubit>().state.digest(hideSub: hideSub);
    final projects = context.watch<ProjectsCubit>().projectsOrEmpty;

    if (digest == null) return const SizedBox.shrink();

    if (digest.isEmpty) {
      return EmptyState(
        icon: Lens.today.icon,
        title: 'วันนี้ยังว่าง',
        message:
            'ไม่มีงานค้างและไม่มีนัด แตะปุ่ม + ด้านล่างเพื่อเพิ่มงานของวันนี้',
        accent: todayAccent,
        action: EmptyStateAction(
          label: 'เพิ่มงานวันนี้',
          onPressed: () =>
              unawaited(openTaskSheet(context, defaultDate: digest.today)),
        ),
      );
    }

    final next = digest.nextEvent;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 132),
      children: [
        TodaySummary(digest: digest, showCharges: !hideSub),
        if (next != null) NextEventCard(next: next, projects: projects),
        TodaySectionHeader(
          title: 'งานวันนี้',
          count: digest.tasks.total,
          lens: Lens.space,
          onOpen: _openSpace,
        ),
        TodayTaskList(
          tasks: digest.tasks,
          projects: projects,
          onMore: _openSpace,
        ),
        TodaySectionHeader(
          title: 'นัดหมาย',
          count: digest.events.length,
          lens: Lens.time,
          onOpen: () => _openTime(digest.today),
        ),
        TodayEventList(events: digest.events, next: next, projects: projects),
        if (!digest.charges.isEmpty) ...[
          TodaySectionHeader(
            title: 'ใกล้ตัดเงิน',
            count: digest.charges.total,
            lens: Lens.sub,
            onOpen: () => _goTo(Lens.sub),
          ),
          TodayChargeList(
            charges: digest.charges,
            chargedThisMonth: digest.chargedThisMonth,
            onMore: () => _goTo(Lens.sub),
          ),
        ],
      ],
    );
  }
}
