import 'dart:async';

import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/lens_entrance.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/rise_in.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:chronoshifts/features/reminders/domain/reminder.dart';
import 'package:chronoshifts/features/reminders/presentation/reminder_tap_cubit.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/sub_visibility_cubit.dart';
import 'package:chronoshifts/features/settings/presentation/pages/settings_page.dart';
import 'package:chronoshifts/features/shell/add_dispatch.dart';
import 'package:chronoshifts/features/shell/widgets/lens_nav_bar.dart';
import 'package:chronoshifts/features/space/presentation/cubit/projects_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/tasks_cubit.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_sheet_launcher.dart';
import 'package:chronoshifts/features/sub/presentation/cubit/subscriptions_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/day_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/time_view_cubit.dart';
import 'package:chronoshifts/features/today/presentation/cubit/today_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// หัวจอและหัวข้อไม่ขยายเกินนี้ — ตัวใหญ่อยู่แล้ว ขยายต่อจะไม่พอวางบนจอแคบ
const _headerMaxTextScale = 1.3;

/// กรอบของแอป: หัวจอ + เนื้อของ Lens ปัจจุบัน + แถบล่าง
///
/// สร้างครั้งเดียวและอยู่ยาว ส่วนเนื้อข้างในสลับด้วย `StatefulShellRoute`
/// ซึ่งเก็บ state ของทุกสาขาไว้ให้ (`IndexedStack`)
class AppShell extends StatefulWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell>
    with SingleTickerProviderStateMixin {
  /// เปลี่ยน Lens แล้วหัวจอกับเนื้อจางเข้าและขยับขึ้น — เริ่มที่ 1 เพราะจอแรก
  /// หลัง splash ไม่ต้องเล่น
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: motionPage,
    value: 1,
  );
  late final CurvedAnimation _enterCurve = CurvedAnimation(
    parent: _enter,
    curve: curvePage,
  );

  /// ตัวเลือกของปุ่ม + บน Today เปิดอยู่
  var _choosing = false;

  Lens get _current => Lens.values[widget.navigationShell.currentIndex];

  @override
  void initState() {
    super.initState();
    // แจ้งเตือนที่แตะจนแอปเปิดขึ้นมาถูกเก็บไว้ก่อน shell เกิด listener
    // ด้านล่างไม่เห็นสถานะตั้งต้น จึงต้องหยิบเองหลังเฟรมแรก
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _openReminder(context.read<ReminderTapCubit>().state);
    });
  }

  /// พาไปที่ที่แจ้งเตือนบอก แล้วบอก cubit ว่าพาไปแล้ว
  void _openReminder(ReminderTarget? target) {
    if (target == null) return;
    switch (target) {
      case AgendaTarget(:final date):
        context.read<DayCubit>().selectDate(date);
        context.read<TimeViewCubit>().select(TimeView.agenda);
        widget.navigationShell.goBranch(Lens.time.index);
    }
    context.read<ReminderTapCubit>().consume();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // isCurrentOf แจ้งทุกครั้งที่หน้านี้ขึ้นมาอยู่บนสุดหรือถูกทับ
    _route = ModalRoute.of(context);
    if (ModalRoute.isCurrentOf(context) ?? true) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _leaveHiddenSub();
      });
    }
  }

  ModalRoute<Object?>? _route;

  /// ซ่อน Sub ขณะอยู่ที่ Sub ต้องกลับ Today
  ///
  /// ถ้าหน้าตั้งค่าเปิดทับอยู่ รอจนปิดก่อน การเปลี่ยนสาขาของ go_router แทนที่
  /// เส้นทางทั้งกอง หน้าตั้งค่าที่ผู้ใช้กำลังใช้จะถูกปิดไปด้วย
  void _leaveHiddenSub() {
    if (!(_route?.isCurrent ?? true)) return;
    if (!context.read<SubVisibilityCubit>().state) return;
    if (widget.navigationShell.currentIndex != Lens.sub.index) return;
    widget.navigationShell.goBranch(Lens.today.index);
  }

  @override
  void didUpdateWidget(AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    // ดักที่นี่ ไม่ใช่ตอนแตะแถบล่าง เพราะ Lens เปลี่ยนได้จากที่อื่นด้วย เช่น
    // หัวหมวดและกล่องตัวเลขของ Today หรือการซ่อน Sub
    if (oldWidget.navigationShell.currentIndex !=
        widget.navigationShell.currentIndex) {
      final duration = context.motion(motionPage);
      if (duration == Duration.zero) {
        _enter.value = 1;
      } else {
        _enter.duration = duration;
        unawaited(_enter.forward(from: 0));
      }
    }
  }

  @override
  void dispose() {
    _enterCurve.dispose();
    _enter.dispose();
    super.dispose();
  }

  void _select(Lens lens) {
    if (lens == _current) return;
    hapticSelect(context);
    // เข้า Time จากแถบล่างเปิดนัดหมายของวันนี้เสมอ ไม่ค้างมุมมองหรือวันที่
    // ที่ดูไว้ครั้งก่อน (เจ้าของงานขอ 2026-12-06) แบบเดียวกับกล่องนัดหมาย
    // และหัวหมวดนัดหมายของ Today
    if (lens == Lens.time) {
      context.read<DayCubit>().selectDate(
        dateOnly(context.read<TodayCubit>().state.now),
      );
      context.read<TimeViewCubit>().select(TimeView.agenda);
    }
    widget.navigationShell.goBranch(lens.index);
  }

  void _chooserOpen(bool open) {
    if (mounted) setState(() => _choosing = open);
  }

  @override
  Widget build(BuildContext context) {
    final hideSub = context.watch<SubVisibilityCubit>().state;
    final visibleLenses = hideSub
        ? const [Lens.today, Lens.space, Lens.time]
        : Lens.values;
    final navigationShell = widget.navigationShell;

    return MultiBlocListener(
      listeners: [
        BlocListener<SubVisibilityCubit, bool>(
          listenWhen: (previous, current) => !previous && current,
          listener: (context, hidden) => _leaveHiddenSub(),
        ),
        // นาฬิกาของ Today คือนาฬิกาตัวเดียวที่เดินทุกนาทีและอ่านใหม่ตอนแอป
        // กลับมา ข้ามวันเมื่อไหร่ มุมมองวันของ Time ต้องรู้ด้วย
        BlocListener<TodayCubit, TodayState>(
          listenWhen: (previous, current) =>
              dateOnly(previous.now) != dateOnly(current.now),
          listener: (context, state) =>
              context.read<DayCubit>().followToday(state.now),
        ),
        BlocListener<ReminderTapCubit, ReminderTarget?>(
          listenWhen: (previous, current) => current != null,
          listener: (context, target) => _openReminder(target),
        ),
      ],
      child: Scaffold(
        body: Stack(
          children: [
            RiseIn(
              progress: _enterCurve,
              child: Column(
                children: [
                  SafeArea(
                    bottom: false,
                    // ตัวเลขบนป้ายบริบทนับขึ้นทุกครั้งที่เปลี่ยน Lens
                    child: LensEntrance(
                      replay: _current,
                      child: _Header(lens: _current),
                    ),
                  ),
                  // Navigator ซ้อนของแต่ละสาขามี barrier ที่ซ่อน semantics
                  // ของทุกอย่างที่วาดก่อนหน้าในกล่องเดียวกัน ถ้าไม่กั้นไว้
                  // หัวจอทั้งแถบ รวมปุ่มตั้งค่า จะหายไปจาก screen reader
                  Expanded(
                    child: Semantics(container: true, child: navigationShell),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: LensNavBar(
                lenses: visibleLenses,
                current: _current,
                addOpen: _choosing,
                onSelect: _select,
                onAdd: () {
                  hapticSelect(context);
                  openAddSheet(context, _current, onChooserOpen: _chooserOpen);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.lens});

  final Lens lens;

  /// ข้อความบนป้ายบริบท แบ่งเป็นก้อน ว่างระหว่างที่ข้อมูลของ Lens ยังโหลด
  /// ไม่เสร็จ
  List<String> _pieces(BuildContext context) {
    switch (lens) {
      case Lens.today:
        final now = context.watch<TodayCubit>().state.now;
        return [thaiWeekday(now), thaiFullDate(now)];
      case Lens.space:
        final tasks = context.watch<TasksCubit>().state;
        final projects = context.watch<ProjectsCubit>().state;
        if (tasks is! TasksLoaded || projects is! ProjectsLoaded) return [];
        final pending = tasks.tasks.where((task) => !task.done).length;
        return ['ค้าง $pending งาน', '${projects.projects.length} โปรเจกต์'];
      case Lens.time:
        return [context.watch<TimeViewCubit>().state.subtitle];
      case Lens.sub:
        return switch (context.watch<SubscriptionsCubit>().state) {
          SubscriptionsLoaded(:final subscriptions) => [
            '${subscriptions.length} รายการ',
          ],
          SubscriptionsLoading() => [],
        };
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // จอแคบหรือตัวอักษรใหญ่ ปุ่มโปรเจกต์เหลือแค่ไอคอน ชื่อหน้าจะได้ไม่ถูกตัด
    final compact =
        MediaQuery.sizeOf(context).width < scaledLength(context, 320);
    final pieces = _pieces(context);

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _headerMaxTextScale,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: pieces.isEmpty
                        ? const SizedBox.shrink()
                        : _ContextPill(lens: lens, pieces: pieces),
                  ),
                ),
                const SizedBox(width: 10),
                const _SettingsButton(),
              ],
            ),
            // หัวข้อของ Today เป็นคำทักทายที่เลื่อนไปกับเนื้อ (`TodayHeading`)
            // เพราะยาวหลายบรรทัด ตรึงไว้บนหัวจอแล้วจอเตี้ยจะไม่เหลือที่
            // หัวข้อของ Time อยู่ใต้ตัวสลับมุมมองในหน้า Time เอง เพราะวันนี้/
            // นัดหมายใช้วันที่ที่เลือกเป็นหัวข้อ (pop-bento ticket 06)
            if (lens != Lens.today && lens != Lens.time)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        headingLevel: 1,
                        child: Text(
                          lens.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.headlineLarge,
                        ),
                      ),
                    ),
                    if (lens == Lens.space) ...[
                      const SizedBox(width: 10),
                      _AddProjectChip(iconOnly: compact),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// ป้ายบริบททางซ้ายของหัวจอ: จุดสีของ Lens กับข้อความสั้น
///
/// ข้อความเป็นก้อน ไม่พอบรรทัดเดียวให้ขึ้นบรรทัดใหม่ทั้งก้อน ไม่หักคำไทย
/// กลางคำ (docs/troubleshooting/thai-text-squeezed-beside-controls.md)
/// Space คั่นก้อนด้วย "·" ซึ่ง screen reader อ่านเป็นช่องว่าง
class _ContextPill extends StatelessWidget {
  const _ContextPill({required this.lens, required this.pieces});

  final Lens lens;
  final List<String> pieces;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = Theme.of(
      context,
    ).textTheme.labelLarge!.copyWith(color: t.ink, fontWeight: FontWeight.w600);
    final dotted = lens == Lens.space;
    // วันที่ของ Today และคำบรรยายของ Time ไม่ใช่ตัวเลขที่นับ
    final counted = lens == Lens.space || lens == Lens.sub;
    final border = t.raisedBorder;

    return Semantics(
      container: true,
      label: pieces.join(' '),
      child: ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.fromLTRB(12, 8, 14, 8),
          decoration: BoxDecoration(
            color: t.raised,
            border: border == null ? null : Border.all(color: border),
            borderRadius: BorderRadius.circular(radiusChip),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: lens.accent.hex,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Wrap(
                  spacing: 5,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final (index, piece) in pieces.indexed)
                      if (dotted && index < pieces.length - 1)
                        _PillPiece('$piece ·', counted: counted, style: style)
                      else
                        _PillPiece(piece, counted: counted, style: style),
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

/// ก้อนข้อความหนึ่งก้อนบนป้ายบริบท ตัวเลขนับขึ้นเมื่อ [counted]
class _PillPiece extends StatelessWidget {
  const _PillPiece(this.text, {required this.counted, required this.style});

  final String text;
  final bool counted;
  final TextStyle style;

  @override
  Widget build(BuildContext context) =>
      counted ? CountUpText(text, style: style) : Text(text, style: style);
}

/// ปุ่มสร้างโปรเจกต์ โผล่เฉพาะตอนอยู่ Lens Space
class _AddProjectChip extends StatelessWidget {
  const _AddProjectChip({required this.iconOnly});

  final bool iconOnly;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final border = t.raisedBorder;

    return Semantics(
      button: true,
      label: iconOnly ? 'เพิ่มโปรเจกต์' : null,
      child: GestureDetector(
        onTap: () {
          hapticSelect(context);
          unawaited(openProjectSheet(context));
        },
        child: MinTapTarget(
          child: Container(
            padding: EdgeInsets.fromLTRB(10, 8, iconOnly ? 10 : 14, 8),
            decoration: BoxDecoration(
              color: t.raised,
              border: border == null ? null : Border.all(color: border),
              borderRadius: BorderRadius.circular(radiusChip),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_rounded, size: 16, color: t.ink),
                if (!iconOnly) ...[
                  const SizedBox(width: 4),
                  Text(
                    'โปรเจกต์',
                    style: Theme.of(context).textTheme.labelLarge!.copyWith(
                      color: t.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ปุ่มเปิดหน้าตั้งค่า มุมขวาบนของทุก Lens
class _SettingsButton extends StatelessWidget {
  const _SettingsButton();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final border = t.raisedBorder;

    return Semantics(
      button: true,
      label: 'ตั้งค่า',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          hapticSelect(context);
          openSettings(context);
        },
        child: MinTapTarget(
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: t.raised,
              border: border == null ? null : Border.all(color: border),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.tune_rounded, size: 22, color: t.ink),
          ),
        ),
      ),
    );
  }
}
