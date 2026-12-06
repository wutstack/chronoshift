import 'dart:async';

import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/empty_state.dart';
import 'package:chronoshifts/core/widgets/lens_entrance.dart';
import 'package:chronoshifts/features/space/domain/task_grouping.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/projects_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/tasks_cubit.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_sheet_launcher.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_tabs.dart';
import 'package:chronoshifts/features/space/presentation/widgets/space_overview_card.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_group_card.dart';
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

  /// key ของกลุ่มที่ผู้ใช้ยุบไว้ เหตุผลที่อยู่ตรงนี้เหมือน [_expandedGroups]
  final _collapsedGroups = <String>{};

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

  void _toggleCollapsed(String key) => setState(() {
    if (!_collapsedGroups.remove(key)) _collapsedGroups.add(key);
  });

  @override
  Widget build(BuildContext context) {
    final projectsState = context.watch<ProjectsCubit>().state;
    final tasksState = context.watch<TasksCubit>().state;
    final loaded =
        projectsState is ProjectsLoaded && tasksState is TasksLoaded;

    // ทุกครั้งที่เข้า Space เนื้อหาไล่ขึ้นจากบนลงล่างและตัวเลขนับขึ้น
    return LensEntrance(
      ready: loaded,
      child: loaded
          ? _content(context, projectsState, tasksState)
          : const SizedBox.shrink(),
    );
  }

  Widget _content(
    BuildContext context,
    ProjectsLoaded projectsState,
    TasksLoaded tasksState,
  ) {
    final selectedFilterId = context.watch<ProjectFilterCubit>().state;

    // Project filters are local UI state and may outlive an auth owner switch.
    // A project id from User A must not hide Guest/User B's whole dataset.
    // Keep the selection so it can become active again when A returns, but
    // treat it as "ทั้งหมด" whenever that project is not in this dataset.
    final filterId =
        selectedFilterId == inboxFilterId ||
            projectsState.projects.any(
              (project) => project.id == selectedFilterId,
            )
        ? selectedFilterId
        : null;

    final currentDate = widget.todayProvider?.call() ?? today();
    final allGroups = groupTasks(
      projects: projectsState.projects,
      tasks: tasksState.tasks,
      filterId: null,
    );
    final groups = filterId == null
        ? allGroups
        : groupTasks(
            projects: projectsState.projects,
            tasks: tasksState.tasks,
            filterId: filterId,
          );

    // การ์ดสรุปซ้ำกับหัวกลุ่มเมื่อกรองเหลือกลุ่มเดียว จึงโชว์เฉพาะภาพรวม
    final showOverview = filterId == null && groups.isNotEmpty;
    final overviewCount = showOverview ? 1 : 0;

    return Column(
      children: [
        EntranceItem(
          index: 0,
          child: ProjectTabs(
            projects: projectsState.projects,
            selectedId: filterId,
            counts: {
              for (final group in allGroups)
                group.key: summarizeTasks(
                  group.tasks,
                  today: currentDate,
                ).remaining,
            },
            onSelect: (id) => id == null
                ? context.read<ProjectFilterCubit>().selectAll()
                : context.read<ProjectFilterCubit>().select(id),
          ),
        ),
        Expanded(
          child: _EmptySwap(
            child: groups.isEmpty
                ? const EntranceItem(
                    key: ValueKey('space-empty'),
                    index: 1,
                    child: _SpaceEmpty(),
                  )
                : ListView.builder(
                    // แต่ละตัวกรองจำตำแหน่งเลื่อนของตัวเอง
                    // ไม่ลากตำแหน่งจากกลุ่มยาวไปใช้กับกลุ่มสั้น
                    key: PageStorageKey(filterId ?? 'space-all'),
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 132),
                    itemCount: groups.length + overviewCount,
                    itemBuilder: (context, index) {
                      if (showOverview && index == 0) {
                        return EntranceItem(
                          index: 1,
                          child: SpaceOverviewCard(
                            summary: summarizeTasks(
                              allGroups.expand((group) => group.tasks),
                              today: currentDate,
                            ),
                            today: currentDate,
                          ),
                        );
                      }
                      final group = groups[index - overviewCount];
                      final canCollapse = filterId == null;
                      return EntranceItem(
                        // ชิ้นต่อจากแท็บ (และการ์ดสรุปถ้ามี)
                        index: index + 1,
                        child: TaskGroupCard(
                          key: ValueKey(group.key),
                          group: group,
                          today: currentDate,
                          doneExpanded: _expandedGroups.contains(group.key),
                          onToggleDoneSection: () =>
                              _toggleDoneSection(group.key),
                          // ตอนกรองมีกลุ่มเดียว ถ้ายุบอยู่จอจะว่างเปล่า
                          collapsed:
                              canCollapse &&
                              _collapsedGroups.contains(group.key),
                          onToggleCollapsed: canCollapse
                              ? () => _toggleCollapsed(group.key)
                              : null,
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

/// สลับระหว่างจอว่างกับรายการด้วยการจางตาม [motionPage]
///
/// ลดการเคลื่อนไหวแล้วคืนเนื้อหาตรง ๆ ไม่ผ่าน `AnimatedSwitcher` เพราะระยะศูนย์
/// ยังค้างเนื้อหาเดิมไว้หนึ่งเฟรม
/// (docs/troubleshooting/animated-switcher-zero-duration-overlap.md)
class _EmptySwap extends StatelessWidget {
  const _EmptySwap({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duration = context.motion(motionPage);
    if (duration == Duration.zero) return child;
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: curvePage,
      child: child,
    );
  }
}

/// จอว่างตอนยังไม่มีงานเลย พร้อมปุ่มเริ่มต้นสองทาง
class _SpaceEmpty extends StatelessWidget {
  const _SpaceEmpty();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radiusButton),
    );
    const minimumSize = Size(0, 48);

    return EmptyState(
      icon: Icons.task_alt_rounded,
      title: 'ยังไม่มีงาน',
      message: 'แตะปุ่ม + ด้านล่างเพื่อเพิ่มงานแรกของคุณ',
      accent: spaceAccent,
      action: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          EmptyStateAction(
            label: 'เพิ่มงานแรก',
            onPressed: () => unawaited(openTaskSheet(context)),
          ),
          OutlinedButton(
            onPressed: () {
              hapticSelect(context);
              unawaited(openProjectSheet(context));
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: t.ink,
              side: BorderSide(color: t.controlBorder),
              minimumSize: minimumSize,
              shape: shape,
            ),
            child: const Text('สร้างโปรเจกต์'),
          ),
        ],
      ),
    );
  }
}
