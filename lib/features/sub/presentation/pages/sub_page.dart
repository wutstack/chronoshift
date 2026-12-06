import 'dart:async';

import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/dot_separated_text.dart';
import 'package:chronoshifts/core/widgets/empty_state.dart';
import 'package:chronoshifts/core/widgets/rise_in.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/subscription_grouping.dart';
import 'package:chronoshifts/features/sub/domain/subscription_summary.dart';
import 'package:chronoshifts/features/sub/presentation/cubit/subscriptions_cubit.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_card.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_sheet_launcher.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_summary_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Lens Sub — การ์ดสรุป หมวด "ตัดเงินถัดไป" ที่เรียงทุกบริการที่กำลังใช้งาน
/// ตามวันตัดเงินบนเส้นเวลา และหมวด "ยกเลิกแล้ว"
class SubPage extends StatefulWidget {
  const SubPage({super.key, this.todayProvider});

  final DateTime Function()? todayProvider;

  /// ชิ้นในรายการที่ไล่ขึ้นทีละชิ้นตอนเปิด Sub ชิ้นที่เกินนี้ขึ้นพร้อมชิ้น
  /// สุดท้าย รวมแล้ว 500ms ตามกติกา "สั้นไม่เกินครึ่งวินาที" ของ artboard
  /// "Motion · กดเล่นได้" รายการยาวหรือเลื่อนลงไปไกลจะได้ไม่รอนาน
  static const enterSlots = 5;

  @override
  State<SubPage> createState() => _SubPageState();
}

class _SubPageState extends State<SubPage>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  /// บริการที่ยกเลิกแล้วไม่ใช่สิ่งที่ต้องดูทุกวัน ซ่อนได้เมื่อมันเริ่มยาว
  bool _cancelledCollapsed = false;

  /// เส้นเวลาของรายการที่ค่อย ๆ ขึ้นตอนเปิด Sub — สร้างใน initState ไม่ใช่
  /// late ที่สร้างตอนใช้ครั้งแรก
  /// (docs/troubleshooting/late-animation-controller-created-in-dispose.md)
  late final AnimationController _enter;

  /// Sub เป็น Lens ที่เห็นอยู่หรือไม่ — `null` ก่อนรู้ครั้งแรก
  bool? _shown;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _enter = AnimationController(
      vsync: this,
      duration: staggerTotal(SubPage.enterSlots),
      value: 1,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // shell เก็บทุก Lens ไว้ใน IndexedStack และปิด ticker ของ Lens ที่ไม่ได้
    // เห็น การเปิด Sub อีกครั้งจึงเห็นเป็น ticker กลับมาเปิด
    final shown = TickerMode.valuesOf(context).enabled;
    // ยังโหลดไม่เสร็จ รอเล่นตอนรายการมาถึง (ดู build) ไม่งั้นเล่นจบไปตอนจอว่าง
    final loaded =
        context.read<SubscriptionsCubit>().state is SubscriptionsLoaded;
    if (shown && _shown != true && loaded) _playEnter();
    _shown = shown;
  }

  void _playEnter() {
    // ลดการเคลื่อนไหวแล้วขึ้นครบทันที
    if (context.motion(motionPage) == Duration.zero) {
      _enter.value = 1;
      return;
    }
    unawaited(_enter.forward(from: 0));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _enter.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // ยอดเดือนนี้และหัววันขึ้นกับ "วันนี้" แอปถูกเปิดค้างข้ามคืนได้
    // กลับมา foreground แล้วต้องคำนวณใหม่ทันที
    if (state == AppLifecycleState.resumed && mounted) setState(() {});
  }

  void _open(Subscription subscription) =>
      unawaited(openSubscriptionSheet(context, subscription: subscription));

  @override
  Widget build(BuildContext context) {
    return BlocListener<SubscriptionsCubit, SubscriptionsState>(
      // เปิด Sub ก่อนอ่านฐานข้อมูลเสร็จ เล่นตอนรายการมาถึงครั้งแรก — listener
      // ทำงานก่อนวาดเฟรมนั้น รายการจึงเริ่มจากจางเลย ไม่กะพริบ
      listenWhen: (previous, current) =>
          previous is! SubscriptionsLoaded && current is SubscriptionsLoaded,
      listener: (context, _) {
        if (_shown ?? false) _playEnter();
      },
      child: _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final state = context.watch<SubscriptionsCubit>().state;

    if (state is! SubscriptionsLoaded) return const SizedBox.shrink();

    if (state.subscriptions.isEmpty) {
      return EmptyState(
        icon: Icons.credit_card_outlined,
        title: 'ยังไม่มี Subscription',
        message: 'แตะปุ่ม + ด้านล่างเพื่อเพิ่มบริการที่คุณสมัครไว้',
        accent: subAccent,
        action: EmptyStateAction(
          label: 'เพิ่มบริการแรก',
          onPressed: () => unawaited(openSubscriptionSheet(context)),
        ),
      );
    }

    final currentDate = widget.todayProvider?.call() ?? today();
    final groups = groupSubscriptions(state.subscriptions, today: currentDate);
    final summary = buildSubscriptionSummary(
      state.subscriptions,
      today: currentDate,
    );
    final upcomingCount = groups.upcoming.fold(
      0,
      (count, day) => count + day.subscriptions.length,
    );

    final rows = <Widget>[
      if (summary != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 22),
          child: SubscriptionSummaryCard(summary: summary, today: currentDate),
        ),
      if (groups.upcoming.isNotEmpty) ...[
        _SectionHeader(
          title: 'ตัดเงินถัดไป',
          count: upcomingCount,
          // ผูก "ตัดเงิน" ไว้ จอแคบจะตัดเป็น "ตัด" / "เงิน"
          subtitle: 'ทุกบริการที่ใช้งานอยู่ เรียงตามวันที่จะตัด\u2060เงิน',
        ),
        for (final (index, day) in groups.upcoming.indexed)
          ChargeDayGroup(
            key: ValueKey(day.date),
            day: day,
            today: currentDate,
            first: index == 0,
            last: index == groups.upcoming.length - 1,
            onOpen: _open,
          ),
        const SizedBox(height: 24),
      ],
      if (groups.cancelled.isNotEmpty) ...[
        _SectionHeader(
          title: SubscriptionStatus.cancelled.label,
          count: groups.cancelled.length,
          muted: true,
          collapsed: _cancelledCollapsed,
          onToggle: () =>
              setState(() => _cancelledCollapsed = !_cancelledCollapsed),
        ),
        if (!_cancelledCollapsed)
          for (final subscription in groups.cancelled)
            Padding(
              key: ValueKey(subscription.id),
              padding: const EdgeInsets.only(bottom: 8),
              child: SubscriptionCard(
                subscription: subscription,
                onTap: () => _open(subscription),
              ),
            ),
      ],
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 132),
      children: [
        for (final (index, row) in rows.indexed)
          RiseIn(
            key: row.key,
            progress: staggerSlot(_enter, index, slots: SubPage.enterSlots),
            child: row,
          ),
      ],
    );
  }
}

/// หัวหมวด: ชื่อหมวดเป็น heading พร้อมป้ายนับ
///
/// หมวด "ยกเลิกแล้ว" เป็นสีรองและยุบได้ แตะทั้งหัวเพื่อซ่อน/แสดง
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.count,
    this.subtitle,
    this.muted = false,
    this.collapsed = false,
    this.onToggle,
  });

  final String title;
  final String? subtitle;
  final bool muted;
  final int count;
  final bool collapsed;

  /// `null` = หมวดนี้ยุบไม่ได้
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final toggle = onToggle;

    final row = ConstrainedBox(
      // หัวที่แตะยุบได้ต้องสูงพอเป็นเป้าแตะ
      constraints: BoxConstraints(minHeight: toggle == null ? 0 : 48),
      child: Row(
        children: [
          // ชื่อกับป้ายนับอยู่ในแถวของตัวเองที่กินที่ทั้งหมด
          // ถ้าใช้ Flexible คู่กับ Spacer ชื่อจะได้แค่ครึ่งแถวแล้วหักคำ
          // ที่จอแคบ
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    title,
                    style: text.headlineSmall!.copyWith(
                      color: muted ? t.ink2 : null,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  constraints: const BoxConstraints(
                    minWidth: 26,
                    minHeight: 26,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: muted ? t.sunk : subAccent.hex,
                    borderRadius: BorderRadius.circular(radiusChip),
                  ),
                  child: Text(
                    '$count',
                    textAlign: TextAlign.center,
                    style: text.labelLarge!.copyWith(
                      color: muted ? t.ink2 : t.inkOnAccent,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (toggle != null)
            AnimatedRotation(
              turns: collapsed ? -0.25 : 0,
              duration: context.motion(motionPage),
              curve: curvePage,
              child: Icon(Icons.expand_more_rounded, size: 22, color: t.ink2),
            ),
        ],
      ),
    );

    void tap() {
      hapticSelect(context);
      toggle?.call();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            // Android ประกาศ heading จาก headingLevel เท่านั้น
            // (docs/troubleshooting/talkback-heading-not-announced.md)
            container: true,
            header: true,
            headingLevel: 2,
            label: '$title $count รายการ',
            button: toggle == null ? null : true,
            expanded: toggle == null ? null : !collapsed,
            // Android 16 อ่านสถานะกาง/หุบจาก action expand/collapse คู่กับสถานะ
            onExpand: toggle == null || !collapsed ? null : tap,
            onCollapse: toggle == null || collapsed ? null : tap,
            child: toggle == null
                ? ExcludeSemantics(child: row)
                : InkWell(
                    onTap: tap,
                    borderRadius: BorderRadius.circular(radiusInput),
                    child: ExcludeSemantics(child: row),
                  ),
          ),
          if (subtitle case final subtitle?)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              // โหนดของตัวเอง ไม่งั้นไปรวมกับชิ้นของรายการ กรอบของ TalkBack
              // คลุมหัวหมวดไปด้วย (เจอใน smoke)
              child: Semantics(
                container: true,
                child: Text(
                  subtitle,
                  style: text.bodySmall!.copyWith(color: t.ink2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// หัววันหนึ่งวันบนเส้นเวลาของหมวด "ตัดเงินถัดไป" พร้อมการ์ดของวันนั้น
///
/// เส้นเวลาวาดเป็นท่อนต่อกันทีละกลุ่ม แต่ละกลุ่มจึงค่อย ๆ ขึ้นพร้อมเส้นของ
/// ตัวเองได้ จุดของหัววันบอกด้วยสี แต่คำบนหัวบอกความหมายครบเสมอ
class ChargeDayGroup extends StatelessWidget {
  const ChargeDayGroup({
    required this.day,
    required this.today,
    required this.first,
    required this.last,
    required this.onOpen,
    super.key,
  });

  final ChargeDay day;
  final DateTime today;

  /// กลุ่มแรก — เส้นเริ่มที่จุด ไม่ยื่นขึ้นไปเหนือหัว
  final bool first;

  /// กลุ่มสุดท้าย — เส้นจบกลางการ์ดใบท้าย ไม่ลากยาวลงไปเปล่า ๆ
  final bool last;
  final ValueChanged<Subscription> onOpen;

  /// ระยะจากขอบซ้ายถึงการ์ด เป็นที่ของจุดและเส้น
  static const gutter = 24.0;
  static const _dot = 16.0;
  static const _line = 2.0;

  /// เส้นของกลุ่มสุดท้ายจบก่อนก้นการ์ดใบท้ายเท่านี้ ตามดีไซน์
  static const _lastLineInset = 30.0;

  /// ระยะระหว่างกลุ่ม
  static const _groupGap = 14.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final (:dot, :ink) = switch (day.kind) {
      ChargeDayKind.overdue => (dot: t.statusOverdueFg, ink: t.statusOverdueFg),
      ChargeDayKind.today => (
        dot: t.accentInk(subAccent),
        ink: t.accentInk(subAccent),
      ),
      ChargeDayKind.tomorrow || ChargeDayKind.soon => (dot: t.ink, ink: t.ink),
      ChargeDayKind.later => (dot: t.controlBorder, ink: t.ink2),
    };

    // ท่อนของเส้นเวลา สูงเท่ากล่องที่มันอยู่ลบ [bottom] หรือแค่ครึ่งล่าง
    Widget line({double bottom = 0, bool lowerHalf = false}) => Positioned(
      left: (_dot - _line) / 2,
      width: _line,
      top: 0,
      bottom: bottom,
      child: FractionallySizedBox(
        heightFactor: lowerHalf ? 0.5 : 1,
        alignment: Alignment.bottomCenter,
        child: ColoredBox(color: t.line),
      ),
    );

    final heading = Semantics(
      container: true,
      header: true,
      headingLevel: 3,
      label: chargeDaySpokenLabel(day),
      excludeSemantics: true,
      // แถวสูงตามคำบนหัว จุดอยู่กลางแถวเสมอแม้ตัวอักษรใหญ่จนหัวขึ้นสอง
      // บรรทัด เส้นในแถวนี้สูงเท่าแถว กลุ่มแรกเริ่มที่กลางแถวคือที่จุด
      child: Stack(
        children: [
          line(lowerHalf: first),
          Row(
            children: [
              SizedBox(
                width: gutter,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: _dot,
                    height: _dot,
                    decoration: BoxDecoration(
                      color: dot,
                      shape: BoxShape.circle,
                      // ขอบสีพื้นตัดเส้นให้เห็นจุดชัด
                      border: Border.all(color: t.bg, width: 2),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: DotSeparatedText(
                  chargeDayLabel(
                    day,
                    today: today,
                  ).split(DotSeparatedText.separator),
                  style: text.labelLarge!.copyWith(color: ink),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading,
        Stack(
          children: [
            line(bottom: last ? _lastLineInset : 0),
            Padding(
              padding: EdgeInsets.fromLTRB(gutter, 6, 0, last ? 0 : _groupGap),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, subscription) in day.subscriptions.indexed)
                    Padding(
                      key: ValueKey(subscription.id),
                      padding: EdgeInsets.only(top: index == 0 ? 0 : 8),
                      child: SubscriptionCard(
                        subscription: subscription,
                        highlighted: day.kind == ChargeDayKind.today,
                        onTap: () => onOpen(subscription),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
