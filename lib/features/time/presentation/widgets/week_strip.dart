import 'dart:async';
import 'dart:math' as math;

import 'package:chronoshifts/core/domain/calendar_month.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/app_date_field.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// หัวข้อและแถบสัปดาห์จำกัดการขยายตัวอักษรที่เท่านี้ เหมือนหัวจอของ shell
/// และตารางวันของตัวเลือกวันที่ — ขยายต่อแล้วเจ็ดช่องไม่พอวางบนจอ 320
const _maxTextScale = 1.3;

/// หัวข้อของมุมมองวันนี้/นัดหมาย: "ศุกร์ 4" บรรทัดบน "ธันวาคม 2569" บรรทัดล่าง
///
/// แตะหัวข้อแล้วเปิดปฏิทินไปวันไกล ๆ ได้ ปุ่ม "กลับมาวันนี้" อยู่ขวาเมื่อ
/// ไม่ได้ดูวันนี้ ถ้าไม่พอวางแถวเดียวกันลงไปอยู่ใต้หัวข้อ
class DayHeading extends StatelessWidget {
  const DayHeading({
    required this.date,
    required this.today,
    required this.onSelectDate,
    super.key,
  });

  /// วันที่ที่เปิดอยู่
  final DateTime date;

  /// วันนี้ (ตัดเวลาออกแล้ว)
  final DateTime today;
  final ValueChanged<DateTime> onSelectDate;

  static const _buttonGap = 12.0;
  static const _chevron = 20.0;

  Future<void> _pick(BuildContext context) async {
    final picked = await pickAppDate(
      context,
      initial: date,
      accent: timeAccent,
    );
    if (picked != null) onSelectDate(picked);
  }

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxTextScale,
      child: Builder(builder: _build),
    );
  }

  Widget _build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final isToday = date == today;
    final titleStyle = text.headlineLarge!;
    final monthStyle = text.titleMedium!.copyWith(
      color: t.ink2,
      fontWeight: FontWeight.w600,
    );
    final title = thaiWeekdayDay(date);
    final month = thaiMonthYear(date);

    // สองบรรทัดเสมอ "ศุกร์ 4" แล้ว "ธันวาคม 2569" รวมทั้งวันนี้ หัวข้อจะไม่
    // สูงต่ำสลับไปตามว่าเดือนพอวางต่อท้ายไหม (เจ้าของงานขอ 2026-12-06)
    final heading = GestureDetector(
      // screen reader ใช้ปุ่ม "เปิดปฏิทิน" ข้างใน ไม่ต้องมี action ซ้อนอีกชั้น
      excludeFromSemantics: true,
      behavior: HitTestBehavior.opaque,
      onTap: () {
        hapticSelect(context);
        unawaited(_pick(context));
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // หัวข้อกับปุ่มเปิดปฏิทินเป็นคนละโหนด screen reader จะประกาศหัวข้อ
          // เป็น heading และปุ่มเป็นปุ่ม ไม่ใช่รวมเป็นก้อนเดียว
          Semantics(
            container: true,
            header: true,
            headingLevel: 1,
            label: [thaiSpokenDate(date), if (isToday) 'วันนี้'].join(' '),
            excludeSemantics: true,
            child: Text(title, style: titleStyle),
          ),
          Semantics(
            container: true,
            button: true,
            label: 'เปิดปฏิทิน เลือกวันอื่น',
            onTap: () => unawaited(_pick(context)),
            excludeSemantics: true,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(month, style: monthStyle),
                const SizedBox(width: 2),
                Icon(Icons.expand_more_rounded, size: _chevron, color: t.ink2),
              ],
            ),
          ),
        ],
      ),
    );

    if (isToday) return heading;

    // ปุ่มจางเข้าตอนออกจากวันนี้ ไม่โผล่วับ
    final button = TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: context.motion(motionPage),
      curve: curvePage,
      builder: (context, value, child) =>
          Opacity(opacity: value, alwaysIncludeSemantics: true, child: child),
      child: BackToTodayButton(onTap: () => onSelectDate(today)),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final headingWidth = math.max(
          singleLineWidth(context, title, titleStyle),
          singleLineWidth(context, month, monthStyle) + 2 + _chevron,
        );
        final room =
            constraints.maxWidth -
            headingWidth -
            BackToTodayButton.widthOf(context) -
            _buttonGap;
        if (room < 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [heading, const SizedBox(height: 6), button],
          );
        }
        return Row(
          children: [
            Expanded(child: heading),
            const SizedBox(width: _buttonGap),
            button,
          ],
        );
      },
    );
  }
}

/// ปุ่มพื้นทึบสี Today พากลับไปวันนี้ — "กลับมาวันนี้" ของวันนี้/นัดหมาย และ
/// "ไปวันนี้" ของไทม์ไลน์
class BackToTodayButton extends StatelessWidget {
  const BackToTodayButton({
    required this.onTap,
    this.label = defaultLabel,
    super.key,
  });

  final VoidCallback onTap;
  final String label;

  static const defaultLabel = 'กลับมาวันนี้';
  static const _padding = EdgeInsets.symmetric(horizontal: 16, vertical: 9);

  static TextStyle _style(BuildContext context) =>
      Theme.of(context).textTheme.labelLarge!;

  /// ความกว้างของปุ่ม ณ ขนาดตัวอักษรปัจจุบัน
  static double widthOf(BuildContext context, {String label = defaultLabel}) =>
      singleLineWidth(context, label, _style(context)) + _padding.horizontal;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      // โหนดของตัวเอง ไม่งั้นรวมเข้ากับแถวหัวข้อ TalkBack จะไฮไลต์ทั้งแถว
      // เป็นปุ่มนี้ (เจอใน smoke)
      container: true,
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          hapticSelect(context);
          onTap();
        },
        child: MinTapTarget(
          child: ExcludeSemantics(
            child: Container(
              padding: _padding,
              decoration: BoxDecoration(
                color: todayAccent.hex,
                borderRadius: BorderRadius.circular(radiusChip),
              ),
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: _style(context).copyWith(color: t.inkOnAccent),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// แถบจันทร์–อาทิตย์ของสัปดาห์ที่มีวันที่เลือกอยู่
///
/// แตะวันเพื่อเลือก ก้อนสีของวันที่เลือกเลื่อนไปช่องใหม่แบบแถบล่าง ปัดซ้าย/
/// ขวาเพื่อเลื่อนทีละสัปดาห์ (วันที่เลือกเลื่อนไป 7 วัน) แถบเลื่อนตามนิ้ว
/// สัปดาห์ข้างเคียงโผล่เข้ามาให้เห็นระหว่างลาก ปล่อยแล้วเลื่อนเข้าที่
/// (`motionPage`) วันที่เปลี่ยนไปสัปดาห์อื่นจากที่อื่น เช่น "กลับมาวันนี้"
/// ก็เลื่อนเข้ามาจากฝั่งของทิศนั้นเหมือนกัน
///
/// screen reader ปัดไม่ได้ ทุกช่องจึงมี action "สัปดาห์ก่อนหน้า" /
/// "สัปดาห์ถัดไป" ให้เลือกจากเมนูแทน วันที่มีนัดชนมีป้าย "!" ที่มุม
class WeekStrip extends StatefulWidget {
  const WeekStrip({
    required this.date,
    required this.today,
    required this.conflictDays,
    required this.onSelectDate,
    required this.onShiftWeek,
    super.key,
  });

  final DateTime date;

  /// วันนี้ (ตัดเวลาออกแล้ว)
  final DateTime today;

  /// วันที่มีนัดชน (ตัดเวลาออกแล้ว)
  final Set<DateTime> conflictDays;
  final ValueChanged<DateTime> onSelectDate;

  /// เลื่อนไปเท่าจำนวนสัปดาห์ที่ส่งมา บวก = ถัดไป ลบ = ก่อนหน้า
  final ValueChanged<int> onShiftWeek;

  /// ปัดไกลกว่านี้หรือเร็วกว่านี้ถึงนับว่าตั้งใจเปลี่ยนสัปดาห์
  static const swipeDistance = 48.0;
  static const swipeVelocity = 350.0;

  /// ระยะระหว่างสัปดาห์ที่วางเรียงกันตอนเลื่อน เท่าระยะขอบซ้ายขวาของจอ
  /// สัปดาห์ข้างเคียงจึงพ้นขอบจอพอดีตอนแถบอยู่กับที่
  static const pageGap = 32.0;

  @override
  State<WeekStrip> createState() => _WeekStripState();
}

class _WeekStripState extends State<WeekStrip>
    with SingleTickerProviderStateMixin {
  /// ตำแหน่งแนวนอนของสัปดาห์ที่เลือกอยู่ หน่วยเป็นหนึ่งหน้า (ความกว้างแถบ +
  /// [WeekStrip.pageGap]) 0 = อยู่กับที่ บวก = เลื่อนไปทางขวา เห็นสัปดาห์
  /// ก่อนหน้าทางซ้าย ลบ = เลื่อนไปทางซ้าย เห็นสัปดาห์ถัดไปทางขวา
  ///
  /// สร้างใน initState ไม่ใช่ late ที่สร้างตอนใช้ครั้งแรก
  /// (docs/troubleshooting/late-animation-controller-created-in-dispose.md)
  late final AnimationController _slide;

  /// วันที่ที่เลือกของสัปดาห์เดิมที่กำลังเลื่อนออก และฝั่งที่มันอยู่
  /// (1 = ซ้าย, -1 = ขวา) — ตอนลากปกติฝั่งนั้นเป็นสัปดาห์ติดกัน
  ({int side, DateTime date})? _leaving;

  var _dragged = 0.0;

  /// ความกว้างของหนึ่งหน้าเป็นพิกเซล อัปเดตทุกครั้งที่วาด
  var _page = 1.0;

  @override
  void initState() {
    super.initState();
    _slide = AnimationController.unbounded(vsync: this);
  }

  @override
  void didUpdateWidget(WeekStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    final from = weekOf(oldWidget.date).first;
    final to = weekOf(widget.date).first;
    if (from == to) return;
    // สัปดาห์ใหม่ต่อจากตำแหน่งที่นิ้วปล่อย สัปดาห์เดิมย้ายไปอยู่ฝั่งตรงข้าม
    // แล้วทั้งคู่เลื่อนเข้าที่ด้วยกัน ไม่กระโดด
    final side = to.isAfter(from) ? 1 : -1;
    _leaving = (side: side, date: oldWidget.date);
    _slide.value = (_slide.value + side).clamp(-1.0, 1.0);
    _settle();
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  void _settle() => unawaited(
    _slide.animateTo(
      0,
      duration: context.motion(motionPage),
      curve: curvePage,
    ),
  );

  void _shift(int weeks) {
    hapticSelect(context);
    widget.onShiftWeek(weeks);
  }

  void _startDrag(DragStartDetails details) {
    _dragged = 0;
    _slide.stop();
    if (_slide.value == 0) _leaving = null;
  }

  void _updateDrag(DragUpdateDetails details) {
    _dragged += details.delta.dx;
    _slide.value = (_slide.value + details.delta.dx / _page).clamp(-1.0, 1.0);
  }

  void _endDrag(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    final distance = _dragged;
    _dragged = 0;
    final direction = distance.abs() >= WeekStrip.swipeDistance
        ? distance.sign
        : velocity.abs() >= WeekStrip.swipeVelocity
        ? velocity.sign
        : 0.0;
    // ปัดไปทางซ้าย (ค่าติดลบ) = ไปสัปดาห์ถัดไป แบบเดียวกับพลิกหน้า
    if (direction < 0) _shift(1);
    if (direction > 0) _shift(-1);
    // สัปดาห์ไม่เปลี่ยนก็เด้งกลับที่เดิม เปลี่ยนแล้ว didUpdateWidget เลื่อนต่อ
    _settle();
  }

  void _cancelDrag() {
    _dragged = 0;
    _settle();
  }

  /// วันเดียวกันของสัปดาห์ข้างเคียงฝั่ง [side]
  DateTime _neighborOf(int side) {
    final leaving = _leaving;
    if (leaving != null && leaving.side == side) return leaving.date;
    final date = widget.date;
    return DateTime(
      date.year,
      date.month,
      date.day - DateTime.daysPerWeek * side,
    );
  }

  @override
  Widget build(BuildContext context) {
    final actions = {
      const CustomSemanticsAction(label: 'สัปดาห์ก่อนหน้า'): () => _shift(-1),
      const CustomSemanticsAction(label: 'สัปดาห์ถัดไป'): () => _shift(1),
    };

    Widget week(DateTime selected, {required bool current}) {
      final days = weekOf(selected);
      return _WeekRow(
        days: days,
        selected: selected,
        today: widget.today,
        conflictDays: widget.conflictDays,
        actions: actions,
        current: current,
        onSelect: (day) {
          if (day == widget.date) return;
          hapticSelect(context);
          widget.onSelectDate(day);
        },
      );
    }

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxTextScale,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragStart: _startDrag,
        onHorizontalDragUpdate: _updateDrag,
        onHorizontalDragEnd: _endDrag,
        onHorizontalDragCancel: _cancelDrag,
        child: Padding(
          // เว้นที่ให้ป้าย "!" ที่ยื่นเหนือมุมช่อง ช่องว่างระหว่างช่องอยู่ใน
          // ช่องเองครึ่งละข้าง แตะช่องว่างก็โดนวันที่ใกล้ที่สุด เป้าแตะจะได้
          // กว้างเต็มหนึ่งในเจ็ดของแถบ
          padding: const EdgeInsets.only(top: 6),
          child: LayoutBuilder(
            builder: (context, constraints) {
              _page = constraints.maxWidth + WeekStrip.pageGap;
              return AnimatedBuilder(
                animation: _slide,
                builder: (context, _) {
                  final offset = _slide.value;
                  final side = offset > 0 ? 1 : (offset < 0 ? -1 : 0);
                  final neighbor = side == 0 ? null : _neighborOf(side);
                  // สัปดาห์ละชั้น key ตามวันจันทร์ ชั้นที่สลับจากสัปดาห์
                  // ปัจจุบันไปเป็นสัปดาห์ข้างเคียงจึงเป็นชิ้นเดิม ก้อนสี
                  // ไม่กระโดด
                  Widget layer(
                    DateTime selected,
                    double dx, {
                    required bool current,
                  }) =>
                      KeyedSubtree(
                        key: ValueKey(weekOf(selected).first),
                        child: Transform.translate(
                          offset: Offset(dx * _page, 0),
                          child: week(selected, current: current),
                        ),
                      );
                  return OverflowBox(
                    // สูงเท่าแถว ไม่ใช่สูงเต็มที่ ซึ่งไม่มีขอบเมื่ออยู่ใน
                    // ListView
                    fit: OverflowBoxFit.deferToChild,
                    minWidth: constraints.maxWidth + _DayCell.gap,
                    maxWidth: constraints.maxWidth + _DayCell.gap,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        if (neighbor != null)
                          layer(neighbor, offset - side, current: false),
                        layer(widget.date, offset, current: true),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

/// เจ็ดช่องของหนึ่งสัปดาห์ ก้อนสีของวันที่เลือกเป็นชั้นเดียวที่เลื่อนระหว่าง
/// ช่อง วาดทับพื้นของช่องแต่อยู่ใต้ตัวอักษร
///
/// สัปดาห์ข้างเคียงที่โผล่มาระหว่างเลื่อน ([current] เป็นเท็จ) แตะไม่ได้และ
/// ไม่อยู่ใน semantics
class _WeekRow extends StatelessWidget {
  const _WeekRow({
    required this.days,
    required this.selected,
    required this.today,
    required this.conflictDays,
    required this.actions,
    required this.current,
    required this.onSelect,
  });

  final List<DateTime> days;
  final DateTime selected;
  final DateTime today;
  final Set<DateTime> conflictDays;
  final Map<CustomSemanticsAction, VoidCallback> actions;
  final bool current;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final border = t.raisedBorder;
    final index = days.indexOf(selected);
    final shape = BorderRadius.circular(_DayCell.radius);

    return IgnorePointer(
      ignoring: !current,
      child: ExcludeSemantics(
        excluding: !current,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final cell = constraints.maxWidth / days.length;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  // พื้นของช่องไม่มีลูก ต้องยืดเต็มความสูงเอง ไม่งั้นสูงศูนย์
                  // เหลือแต่เส้นขอบ (เจอบน AVD)
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final _ in days)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: _DayCell.gap / 2,
                            ),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: t.surface,
                                border: border == null
                                    ? null
                                    : Border.all(color: border),
                                borderRadius: shape,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (index >= 0)
                  AnimatedPositioned(
                    duration: context.motion(motionNav),
                    curve: curveNav,
                    left: index * cell + _DayCell.gap / 2,
                    width: cell - _DayCell.gap,
                    top: 0,
                    bottom: 0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: timeAccent.hex,
                        borderRadius: shape,
                      ),
                    ),
                  ),
                Row(
                  children: [
                    for (final day in days)
                      Expanded(
                        child: _DayCell(
                          day: day,
                          selected: day == selected,
                          isToday: day == today,
                          hasConflict: conflictDays.contains(day),
                          actions: actions,
                          onTap: () => onSelect(day),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// ตัวอักษรของช่องวันหนึ่งช่อง — พื้นและก้อนสีอยู่ใน [_WeekRow]
class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.selected,
    required this.isToday,
    required this.hasConflict,
    required this.actions,
    required this.onTap,
  });

  final DateTime day;
  final bool selected;
  final bool isToday;
  final bool hasConflict;
  final Map<CustomSemanticsAction, VoidCallback> actions;
  final VoidCallback onTap;

  static const _minHeight = 64.0;
  static const radius = 18.0;

  /// ระยะห่างระหว่างช่อง อยู่ในเป้าแตะของช่องครึ่งละข้าง
  static const gap = 6.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final duration = context.motion(motionNav);
    final weekdayStyle = text.bodySmall!.copyWith(
      color: selected ? t.inkOnAccent : t.ink2,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
    );
    final numberStyle = text.titleSmall!.copyWith(
      color: selected ? t.inkOnAccent : t.ink,
      fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
      height: 1.15,
    );

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: [
        thaiSpokenDate(day),
        if (isToday) 'วันนี้',
        if (hasConflict) 'มีนัดชนกัน',
      ].join(' '),
      customSemanticsActions: actions,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ExcludeSemantics(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                margin: const EdgeInsets.symmetric(horizontal: gap / 2),
                constraints: const BoxConstraints(minHeight: _minHeight),
                padding: const EdgeInsets.symmetric(vertical: 8),
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedDefaultTextStyle(
                      duration: duration,
                      curve: curveNavFill,
                      style: weekdayStyle,
                      child: Text(thaiWeekdayNarrow(day), maxLines: 1),
                    ),
                    AnimatedDefaultTextStyle(
                      duration: duration,
                      curve: curveNavFill,
                      style: numberStyle,
                      child: Text('${day.day}', maxLines: 1),
                    ),
                    // จุดบอกวันนี้แบบเดียวกับตัวเลือกวันที่ ช่องอื่นเว้นที่
                    // ไว้เท่ากัน ตัวเลขทุกช่องจะได้อยู่แนวเดียวกัน
                    AnimatedContainer(
                      duration: duration,
                      curve: curveNavFill,
                      width: 5,
                      height: 5,
                      margin: const EdgeInsets.only(top: 3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: !isToday
                            ? t.inkOnAccent.withValues(alpha: 0)
                            : selected
                            ? t.inkOnAccent
                            : t.accentInk(todayAccent),
                      ),
                    ),
                  ],
                ),
              ),
              // ยื่นออกนอกมุมช่องเข้าไปในช่องว่าง ช่องแคบตัวอักษรใหญ่ป้ายจะได้
              // ไม่บังชื่อวัน (เจอใน smoke ที่ 320 × 1.3)
              if (hasConflict)
                const Positioned(
                  top: -9,
                  right: gap / 2 - 8,
                  child: ConflictMark(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ป้ายวงกลม "!" ของวันที่มีนัดชน — ความหมายอยู่ใน semantics ของช่องวัน
///
/// ขนาดคงที่ไม่ขยายตามตัวอักษร ป้ายใหญ่ขึ้นแล้วบังชื่อวันในช่องที่แคบ
class ConflictMark extends StatelessWidget {
  const ConflictMark({this.ring, super.key});

  /// สีขอบรอบป้าย ไม่ส่ง = พื้นหลังของจอ ใช้สีของพื้นที่ป้ายวางทับ ป้ายจะได้
  /// แยกจากช่องที่เลือกซึ่งเป็นสีสดเหมือนกัน
  final Color? ring;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = Theme.of(context).textTheme.labelMedium!.copyWith(
      color: t.conflictBadgeInk,
      fontWeight: FontWeight.w800,
      letterSpacing: 0,
      height: 1,
    );

    return MediaQuery.withNoTextScaling(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: t.conflictBadgeFill,
          border: Border.all(color: ring ?? t.bg, width: 2),
        ),
        child: Text('!', style: style),
      ),
    );
  }

  static const size = 18.0;
}
