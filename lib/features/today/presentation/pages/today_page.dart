import 'dart:async';

import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/empty_state.dart';
import 'package:chronoshifts/core/widgets/lens_entrance.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/sub_visibility_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/projects_cubit.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_sheet_launcher.dart';
import 'package:chronoshifts/features/time/presentation/cubit/day_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/time_view_cubit.dart';
import 'package:chronoshifts/features/today/domain/today_digest.dart';
import 'package:chronoshifts/features/today/presentation/cubit/today_cubit.dart';
import 'package:chronoshifts/features/today/presentation/widgets/today_bento.dart';
import 'package:chronoshifts/features/today/presentation/widgets/today_celebration.dart';
import 'package:chronoshifts/features/today/presentation/widgets/today_heading.dart';
import 'package:chronoshifts/features/today/presentation/widgets/today_sections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// ระยะขอบซ้ายขวาของเนื้อหา เท่ากับหัวจอของ shell
const _inset = 16.0;

/// Lens Today — ทุกอย่างของวันนี้ในหน้าเดียว และเป็นหน้าแรกหลัง splash
/// (ADR-0008, หน้าตา Pop Bento ตาม ADR-0009)
///
/// กติกาว่าอะไรขึ้นอยู่ใน `buildTodayDigest` หน้านี้แค่วาดและพาไป Lens อื่น
class TodayPage extends StatefulWidget {
  const TodayPage({super.key});

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final TodayCubit _today;

  /// พลุและสติกเกอร์ตอนเคลียร์งานวันนี้ครบ — อยู่ที่หน้า ไม่ใช่ที่หมวดงาน
  /// เพราะงานสุดท้ายหายแล้ววันนี้อาจว่างทั้งหน้า และหมวดงานอยู่ใน ListView
  /// ที่ทิ้งวิดเจ็ตนอกจอได้
  late final AnimationController _burst;

  /// รายการงานวันนี้ที่เห็นครั้งล่าสุด ใช้เทียบว่างานหมดเพราะอะไร
  TodayList<TodayTask>? _tasks;

  /// id ของงานที่ผู้ใช้ติ๊กจากหน้านี้และยังไม่หลุดจากรายการ
  final _tickedHere = <String>{};

  /// กำลังฉลองอยู่ — จบเมื่อออกจากหน้าหรือมีงานวันนี้เข้ามาใหม่
  var _celebrating = false;

  /// สติกเกอร์ประกาศให้ screen reader ฟังไปแล้ว
  var _announced = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _today = context.read<TodayCubit>()..startTicking();
    // สร้างตรงนี้ ไม่ใช่ตอนใช้ครั้งแรก หน้าที่ไม่เคยมีข้อมูลจะได้ไม่ไปสร้าง
    // ตัวจับเวลาใหม่ตอน dispose ซึ่งต้นไม้ถูกถอดไปแล้ว
    _burst = AnimationController(vsync: this, duration: motionCelebrate);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // shell ปิด ticker ของ Lens ที่ไม่ได้เห็น — ออกจากหน้าแล้วกลับมา หมวดงาน
    // เป็นข้อความว่างเดิม ไม่ฉลองซ้ำ
    if (!TickerMode.valuesOf(context).enabled) _endCelebration();
  }

  @override
  void dispose() {
    _today.stopTicking();
    WidgetsBinding.instance.removeObserver(this);
    _burst.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // ตัวจับเวลาอาจไม่เดินตอนแอปอยู่เบื้องหลัง กลับมาแล้วต้องอ่านนาฬิกาใหม่
    // ทันที ไม่งั้นนัดถัดไปหรือวันที่จะค้างจนถึงต้นนาทีถัดไป
    if (state == AppLifecycleState.resumed && mounted) _today.refresh();
  }

  /// เทียบรายการงานวันนี้กับครั้งก่อน แล้วเริ่มหรือจบการฉลอง
  ///
  /// เรียกระหว่าง build ก่อนสร้างหมวดงาน — ตอนเริ่มยังไม่มีสติกเกอร์ฟัง
  /// [_burst] อยู่ ตั้งค่าตรงนี้จึงไม่ไปสั่งวาดใหม่กลางการ build
  void _noteTasks(TodayList<TodayTask> tasks) {
    final before = _tasks;
    _tasks = tasks;
    if (before == null) return;

    // มีงานวันนี้เข้ามาใหม่ สติกเกอร์หลีกให้รายการ
    if (!tasks.isEmpty) _endCelebration();
    if (clearedByTicking(before: before, after: tasks, ticked: _tickedHere)) {
      _celebrate();
    }

    final present = {for (final row in tasks.items) row.task.id};
    _tickedHere.retainWhere(present.contains);
  }

  void _celebrate() {
    _celebrating = true;
    _announced = false;
    // ลดการเคลื่อนไหว: ไม่มีพลุ สติกเกอร์อยู่ที่ขนาดจริงตั้งแต่เฟรมแรก
    if (context.motion(motionCelebrate) == Duration.zero) {
      _burst.value = 1;
      return;
    }
    unawaited(_burst.forward(from: 0));
  }

  void _endCelebration() {
    if (!_celebrating) return;
    _celebrating = false;
    _burst.stop();
  }

  /// สติกเกอร์ของหมวดงาน หรือ `null` ถ้าไม่ได้ฉลอง
  Widget? _celebration() {
    if (!_celebrating) return null;
    final announce = !_announced;
    if (announce) {
      // ประกาศในเฟรมแรกที่สติกเกอร์ขึ้นเท่านั้น
      WidgetsBinding.instance.addPostFrameCallback((_) => _announced = true);
    }
    return TodayCelebration(burst: _burst, announce: announce);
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

  void _openSub() => _goTo(Lens.sub);

  @override
  Widget build(BuildContext context) {
    final hideSub = context.watch<SubVisibilityCubit>().state;
    final state = context.watch<TodayCubit>().state;
    final digest = state.digest(hideSub: hideSub);

    // ทุกครั้งที่เข้า Today เนื้อหาไล่ขึ้นจากบนลงล่างและตัวเลขนับขึ้น
    // เปิดแอปก่อนอ่านฐานข้อมูลเสร็จ เล่นตอนข้อมูลมาถึง
    return LensEntrance(
      ready: digest != null,
      child: digest == null
          ? const SizedBox.shrink()
          : _content(context, digest, hideSub: hideSub),
    );
  }

  Widget _content(
    BuildContext context,
    TodayDigest digest, {
    required bool hideSub,
  }) {
    final projects = context.watch<ProjectsCubit>().projectsOrEmpty;
    _noteTasks(digest.tasks);

    // ชิ้นที่ [slot] ของการไล่ขึ้น ห่อระยะขอบด้วย
    Widget pad(Widget child, {required int slot}) => EntranceItem(
      index: slot,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _inset),
        child: child,
      ),
    );

    // งานสุดท้ายหายแล้ววันนี้อาจว่างทั้งหน้า ระหว่างฉลองยังคงโครงเดิมไว้
    // สติกเกอร์จะได้อยู่ในที่ของหมวดงาน
    if (digest.isEmpty && !_celebrating) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(0, 4, 0, 132),
        children: [
          pad(TodayHeading(digest: digest), slot: 0),
          const SizedBox(height: 18),
          pad(
            _EmptyToday(
              onAdd: () =>
                  unawaited(openTaskSheet(context, defaultDate: digest.today)),
            ),
            slot: 1,
          ),
        ],
      );
    }

    final next = digest.nextEvent;
    // ชิ้นหลังการ์ดนัดถัดไปขยับขึ้นหนึ่งช่องเมื่อไม่มีการ์ดนั้น
    final afterNext = next == null ? 2 : 3;

    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 4, 0, 132),
      children: [
        pad(TodayHeading(digest: digest), slot: 0),
        const SizedBox(height: 18),
        pad(
          TodayBento(
            digest: digest,
            showCharges: !hideSub,
            onOpenTasks: _openSpace,
            onOpenEvents: () => _openTime(digest.today),
            onOpenCharges: _openSub,
          ),
          slot: 1,
        ),
        if (next != null) ...[
          const SizedBox(height: 14),
          pad(NextEventCard(next: next, projects: projects), slot: 2),
        ],
        pad(
          TodaySectionHeader(
            title: 'งานวันนี้',
            count: digest.tasks.total,
            lens: Lens.space,
            onOpen: _openSpace,
          ),
          slot: afterNext,
        ),
        pad(
          TodayTaskList(
            tasks: digest.tasks,
            projects: projects,
            onMore: _openSpace,
            onTicked: _tickedHere.add,
            celebration: _celebration(),
          ),
          slot: afterNext,
        ),
        pad(
          TodaySectionHeader(
            title: 'นัดหมาย',
            count: digest.events.length,
            lens: Lens.time,
            onOpen: () => _openTime(digest.today),
          ),
          slot: afterNext + 1,
        ),
        pad(
          TodayEventList(events: digest.events, next: next, projects: projects),
          slot: afterNext + 1,
        ),
        if (!digest.charges.isEmpty) ...[
          pad(
            TodaySectionHeader(
              title: 'ใกล้ตัดเงิน',
              count: digest.charges.total,
              lens: Lens.sub,
              onOpen: _openSub,
            ),
            slot: afterNext + 2,
          ),
          EntranceItem(
            index: afterNext + 2,
            child: TodayChargeList(
              charges: digest.charges,
              chargedThisMonth: digest.chargedThisMonth,
              onMore: _openSub,
              inset: _inset,
            ),
          ),
        ],
      ],
    );
  }
}

/// วันนี้ไม่มีงาน นัด หรือบริการที่ใกล้ตัดเงินเลย ชวนเพิ่มงานของวันนี้
///
/// หัวข้อ "วันนี้ยังว่าง" อยู่ใน `TodayHeading` แล้ว การ์ดนี้จึงไม่มีหัวข้อซ้ำ
class _EmptyToday extends StatelessWidget {
  const _EmptyToday({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final border = t.raisedBorder;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
      decoration: BoxDecoration(
        color: t.raised,
        border: border == null ? null : Border.all(color: border),
        borderRadius: BorderRadius.circular(radiusTile),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: todayAccent.hex,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(Lens.today.icon, size: 24, color: t.inkOnAccent),
          ),
          const SizedBox(height: 14),
          Text(
            'ไม่มีงานค้างและไม่มีนัด แตะปุ่ม + ด้านล่างเพื่อเพิ่มงานของวันนี้',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium!.copyWith(color: t.ink2, height: 1.5),
          ),
          const SizedBox(height: 16),
          EmptyStateAction(label: 'เพิ่มงานวันนี้', onPressed: onAdd),
        ],
      ),
    );
  }
}
