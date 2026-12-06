import 'dart:async';
import 'dart:math' as math;

import 'package:chronoshifts/core/domain/date_status.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/dashed_border.dart';
import 'package:chronoshifts/core/widgets/lens_entrance.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/domain/task_grouping.dart';
import 'package:chronoshifts/features/time/domain/gantt.dart';
import 'package:chronoshifts/features/time/presentation/cubit/time_view_cubit.dart';
import 'package:chronoshifts/features/time/presentation/widgets/week_strip.dart';
import 'package:flutter/material.dart';

// ขนาดจาก artboard "Time · ไทม์ไลน์" ยกเว้นความสูงแถว ซึ่งดีไซน์ใช้ 40
// แต่ชื่อในคอลัมน์ซ้ายเป็นเป้าแตะ แอปให้เป้าแตะสูงอย่างน้อย 48 ทุกที่
const _dayWidth = 36.0;
const _labelWidth = 136.0;
const _rowHeight = 48.0;
const _headHeight = 44.0;
const _barHeight = 24.0;
const _bandHeight = 20.0;

/// แถบเว้นจากเส้นแบ่งวันข้างละเท่านี้ แถบที่ติดกันจะได้ไม่กลืนเป็นก้อนเดียว
const _barInset = 3.0;

/// ระยะที่เผื่อไว้ทางซ้ายของวันนี้ตอนเลื่อนจอมาให้ — ราวสามวันตามภาพ
/// จอแคบใช้น้อยกว่านี้ (`_GanttViewState._todayTarget`)
const _todayLeadIn = 120.0;

/// ชิปวันที่ห่างจากขอบช่องมองเท่านี้
const _chipMargin = 6.0;

/// ป้ายเลยกำหนดห่างจากปลายแถบเท่านี้
const _pillMargin = 4.0;

/// ตัวอักษรบนตาราง (ชิป ป้าย คำอธิบาย) ขยายได้ไม่เกินนี้ เหมือนหัวข้อของ Time
const _maxGridTextScale = 1.3;

/// หัวตารางขยายได้น้อยกว่า ช่องวันกว้างคงที่ ขยายเกินนี้ตัวเลขจะล้นวงกลม
const _maxHeaderTextScale = 1.2;

/// คำบนปุ่มพากลับไปวันนี้ของไทม์ไลน์
const _goTodayLabel = 'ไปวันนี้';

/// หัวข้อของไทม์ไลน์: "ไทม์ไลน์" คำบรรยาย และปุ่ม "ไปวันนี้"
///
/// ปุ่มขึ้นเฉพาะตอนวันนี้เลื่อนหลุดจอ แต่จองที่ไว้เสมอ หัวข้อจะได้ไม่ขยับ
/// และตารางไม่กระตุกระหว่างที่ผู้ใช้เลื่อนข้ามวันนี้ไปมา
class TimelineHeading extends StatelessWidget {
  const TimelineHeading({
    this.pieces = const [],
    this.onGoToday,
    this.showGoToday = false,
    super.key,
  });

  /// คำบรรยายใต้หัวข้อทีละก้อน เช่น "2 โปรเจกต์" กับ "6 งานที่มีวันที่"
  final List<String> pieces;

  /// `null` = ไม่มีปุ่มไปวันนี้ เช่น ตอนไทม์ไลน์ยังว่าง
  final VoidCallback? onGoToday;
  final bool showGoToday;

  static const _buttonGap = 12.0;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxGridTextScale,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Builder(builder: _build),
      ),
    );
  }

  Widget _build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final title = TimeView.gantt.label;
    final titleStyle = text.headlineLarge!;
    final subtitleStyle = text.labelLarge!.copyWith(
      color: t.ink2,
      fontWeight: FontWeight.w600,
    );

    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          headingLevel: 1,
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: titleStyle,
          ),
        ),
        if (pieces.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            // แต่ละก้อนขึ้นบรรทัดใหม่ทั้งก้อน "โปรเจกต์" จะได้ไม่หักกลางคำ
            // จุดคั่นติดท้ายก้อนก่อนหน้า บรรทัดใหม่จะได้ไม่ขึ้นต้นด้วยจุด
            child: Semantics(
              label: pieces.join(' '),
              excludeSemantics: true,
              child: Wrap(
                spacing: 6,
                runSpacing: 2,
                children: [
                  for (var i = 0; i < pieces.length; i++)
                    CountUpText(
                      i < pieces.length - 1 ? '${pieces[i]} ·' : pieces[i],
                      maxLines: 1,
                      softWrap: false,
                      style: subtitleStyle,
                    ),
                ],
              ),
            ),
          ),
      ],
    );

    final goToday = onGoToday;
    if (goToday == null) return heading;

    final button = Visibility(
      visible: showGoToday,
      maintainSize: true,
      maintainAnimation: true,
      maintainState: true,
      child: BackToTodayButton(label: _goTodayLabel, onTap: goToday),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final room =
            constraints.maxWidth -
            singleLineWidth(context, title, titleStyle) -
            BackToTodayButton.widthOf(context, label: _goTodayLabel) -
            _buttonGap;
        if (room < 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [heading, const SizedBox(height: 6), button],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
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

/// หนึ่งแถวของไทม์ไลน์ คอลัมน์ชื่อ ราง และชิปที่ขอบใช้ลำดับเดียวกัน
///
/// `task` เป็น `null` = แถวของโปรเจกต์ (หรือกล่องเข้าเมื่อ `project` เป็น
/// `null` ด้วย) `span` เป็น `null` = ไม่มีแถบ
typedef _Row = ({
  Project? project,
  Task? task,
  PaletteColor color,
  GanttSpan? span,
});

List<_Row> _rowsOf(List<TaskGroup> groups, DateTime windowStart) => [
  for (final group in groups) ...[
    (
      project: group.project,
      task: null,
      color: paletteColorOf(group.project?.color),
      span: group.project == null
          ? null
          : ganttSpan(
              group.project!.startDate,
              group.project!.endDate,
              windowStart,
            ),
    ),
    for (final task in group.tasks)
      (
        project: group.project,
        task: task,
        color: paletteColorOf(group.project?.color),
        span: ganttSpan(task.startDate, task.endDate, windowStart),
      ),
  ],
];

/// ไทม์ไลน์ Gantt: หัวข้อ ตาราง และคำอธิบายสัญลักษณ์ใต้ตาราง
///
/// คอลัมน์ชื่อค้างซ้าย หัวตารางวันค้างบน ค้างได้ด้วยการวางให้ถูกชั้น — คอลัมน์
/// ชื่ออยู่ในสกรอลล์แนวตั้งแต่อยู่นอกแนวนอน หัวตารางอยู่ในแนวนอนแต่อยู่นอก
/// แนวตั้ง สกรอลล์แนวนอนสองอันจึงต้องวิ่งตามกัน ชิปวันที่ของแถบที่หลุดจอ
/// อยู่ชั้นเดียวกับรางแต่นอกสกรอลล์แนวนอน จึงค้างที่ขอบตอนรางเลื่อน
class GanttView extends StatefulWidget {
  const GanttView({
    required this.projects,
    required this.tasks,
    required this.today,
    required this.onOpenProject,
    required this.onOpenTask,
    super.key,
  });

  final List<Project> projects;
  final List<Task> tasks;
  final DateTime today;

  /// แตะชื่อโปรเจกต์แล้วกระโดดไป Space ที่กรองโปรเจกต์นั้นไว้
  final ValueChanged<Project> onOpenProject;

  /// แตะชื่องานแล้วกระโดดไปดูงานนั้นใน Space เหมือนการ์ดในมุมมองวัน
  final ValueChanged<Task> onOpenTask;

  @override
  State<GanttView> createState() => _GanttViewState();
}

class _GanttViewState extends State<GanttView> {
  final _bodyHorizontal = ScrollController();
  final _headerHorizontal = ScrollController();

  /// ตำแหน่งแนวนอนของกลางช่องวันนี้ ตั้งใหม่ทุกครั้งที่วาด
  double _todayCenter = 0;

  /// วันนี้เลื่อนหลุดจอไปแล้ว ต้องมีปุ่มพากลับ
  bool _todayOffscreen = false;

  @override
  void initState() {
    super.initState();
    _bodyHorizontal.addListener(_onBodyScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToToday());
  }

  @override
  void dispose() {
    _bodyHorizontal
      ..removeListener(_onBodyScroll)
      ..dispose();
    _headerHorizontal.dispose();
    super.dispose();
  }

  void _onBodyScroll() {
    _syncHeader();
    final position = _bodyHorizontal.position;
    final offscreen =
        _todayCenter < position.pixels ||
        _todayCenter > position.pixels + position.viewportDimension;
    if (offscreen != _todayOffscreen) {
      setState(() => _todayOffscreen = offscreen);
    }
  }

  /// หัวตารางไม่รับนิ้วผู้ใช้เอง มันวิ่งตามเนื้อตารางอย่างเดียว
  void _syncHeader() {
    if (!_headerHorizontal.hasClients) return;
    if (_headerHorizontal.offset != _bodyHorizontal.offset) {
      _headerHorizontal.jumpTo(_bodyHorizontal.offset);
    }
  }

  /// ข้อมูลมาเป็น stream — เพิ่มโปรเจกต์ที่เริ่มก่อนหน้าทีหลัง ขอบซ้ายของ
  /// หน้าต่างจะเลื่อน ถ้าไม่เลื่อนจอตาม เส้นวันนี้จะไหลออกนอกจอเอง
  @override
  void didUpdateWidget(GanttView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = ganttWindow(
      projects: oldWidget.projects,
      tasks: oldWidget.tasks,
      today: oldWidget.today,
    );
    if (before.start != _window().start) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToToday());
    }
  }

  /// ตำแหน่งที่เห็นวันนี้พร้อมที่ทางซ้ายไว้ดูว่าอะไรเพิ่งผ่านไป
  ///
  /// วันนี้ไม่เลยกลางช่องมอง จอ 320 เห็นรางแค่ราวห้าวัน ถ้าเผื่อซ้ายเต็ม
  /// [_todayLeadIn] วันนี้จะไปอยู่ชิดขวาและเห็นอนาคตไม่ถึงวัน (เจอใน smoke)
  double _todayTarget() {
    final half = _bodyHorizontal.position.viewportDimension / 2 - _dayWidth / 2;
    return dateOnly(widget.today).difference(_window().start).inDays *
            _dayWidth -
        math.min(_todayLeadIn, half);
  }

  /// เปิดมาต้องเห็นวันนี้เลย ไม่ใช่เห็นขอบซ้ายที่อาจเป็นเมื่อสองเดือนก่อน
  ///
  /// กระโดด ไม่เลื่อนแบบมีอนิเมชัน ระหว่างที่สกรอลล์เลื่อนเองมันไม่รับแตะ
  /// (docs/troubleshooting/tap-ignored-during-scroll-animation.md)
  void _jumpToToday() {
    if (!mounted || !_bodyHorizontal.hasClients) return;
    _bodyHorizontal.jumpTo(
      _todayTarget().clamp(0, _bodyHorizontal.position.maxScrollExtent),
    );
  }

  void _goToToday() => _scrollTo(_todayTarget());

  /// แตะชิปที่ขอบแล้วเลื่อนจนเห็นแถบนั้น
  void _reveal(GanttSpan span, GanttSide side) {
    if (!_bodyHorizontal.hasClients) return;
    final visibleDays = _bodyHorizontal.position.viewportDimension / _dayWidth;
    _scrollTo(
      ganttRevealStart(span, visibleDays: visibleDays, side: side) * _dayWidth,
    );
  }

  /// เลื่อนรางไปที่ [target] ทันทีเมื่อเครื่องตั้งลดการเคลื่อนไหว
  void _scrollTo(double target) {
    if (!_bodyHorizontal.hasClients) return;
    final clamped = target.clamp(0.0, _bodyHorizontal.position.maxScrollExtent);
    final duration = context.motion(motionPage);
    if (duration == Duration.zero) {
      _bodyHorizontal.jumpTo(clamped);
      return;
    }
    unawaited(
      _bodyHorizontal.animateTo(clamped, duration: duration, curve: curvePage),
    );
  }

  GanttWindow _window() => ganttWindow(
    projects: widget.projects,
    tasks: widget.tasks,
    today: widget.today,
  );

  @override
  Widget build(BuildContext context) {
    final window = _window();
    final groups = ganttGroups(projects: widget.projects, tasks: widget.tasks);
    final rows = _rowsOf(groups, window.start);
    _todayCenter =
        dateOnly(widget.today).difference(window.start).inDays * _dayWidth +
        _dayWidth / 2;

    final projectCount = groups.where((g) => g.project != null).length;
    final taskCount = groups.fold(0, (sum, g) => sum + g.tasks.length);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EntranceItem(
          index: 0,
          child: TimelineHeading(
            pieces: [
              if (projectCount > 0) '$projectCount โปรเจกต์',
              if (taskCount > 0) '$taskCount งานที่มีวันที่',
            ],
            onGoToday: _goToToday,
            showGoToday: _todayOffscreen,
          ),
        ),
        // ตารางขึ้นทั้งก้อนต่อจากหัวข้อ แล้วแถวในตารางไล่ขึ้นทีละแถว
        Expanded(
          child: EntranceItem(
            index: 1,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: _maxGridTextScale,
              child: _grid(context, window, rows),
            ),
          ),
        ),
      ],
    );
  }

  Widget _grid(BuildContext context, GanttWindow window, List<_Row> rows) {
    final t = context.tokens;
    final trackWidth = window.dayCount * _dayWidth;

    return Column(
      children: [
        DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: t.line)),
          ),
          child: Row(
            children: [
              const _CornerCell(),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  controller: _headerHorizontal,
                  physics: const NeverScrollableScrollPhysics(),
                  child: _DayHeader(window: window, today: widget.today),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 132),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: t.line)),
                  ),
                  child: SizedBox(
                    height: rows.length * _rowHeight,
                    child: Row(
                      children: [
                        // เส้นคั่นเป็น border ข้างในความกว้าง _labelWidth
                        // เหมือน _CornerCell เป๊ะ ๆ ถ้าเอา Container(width: 1)
                        // มาคั่นข้างนอก ช่องวันของหัวตารางกับของรางจะ
                        // เหลื่อมกันหนึ่งพิกเซล และ maxScrollExtent สองฝั่ง
                        // จะไม่เท่ากัน
                        Container(
                          width: _labelWidth,
                          decoration: BoxDecoration(
                            color: t.timelineDay,
                            border: Border(right: BorderSide(color: t.line)),
                          ),
                          child: _LabelColumn(
                            rows: rows,
                            scrollController: _bodyHorizontal,
                            onOpenProject: widget.onOpenProject,
                            onOpenTask: widget.onOpenTask,
                          ),
                        ),
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, constraints) => Stack(
                              children: [
                                Positioned.fill(
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    controller: _bodyHorizontal,
                                    child: SizedBox(
                                      width: trackWidth,
                                      child: _Tracks(
                                        rows: rows,
                                        window: window,
                                        today: widget.today,
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned.fill(
                                  child: ListenableBuilder(
                                    listenable: _bodyHorizontal,
                                    builder: (context, _) => _EdgeLayer(
                                      rows: rows,
                                      offset: _bodyHorizontal.hasClients
                                          ? _bodyHorizontal.offset
                                          : 0,
                                      viewport: constraints.maxWidth,
                                      today: widget.today,
                                      onReveal: _reveal,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _Legend(color: rows.isEmpty ? inboxColor : rows.first.color),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CornerCell extends StatelessWidget {
  const _CornerCell();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Container(
      width: _labelWidth,
      height: _headHeight,
      padding: const EdgeInsets.only(left: 14),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: t.timelineDay,
        border: Border(
          right: BorderSide(color: t.line),
          bottom: BorderSide(color: t.line),
        ),
      ),
      child: Text(
        'โปรเจกต์ / งาน',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelMedium!.copyWith(color: t.ink3),
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.window, required this.today});

  final GanttWindow window;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    // ช่องวันหลายสิบช่องไม่ต้องเป็นจุดหยุดของ screen reader ทีละช่อง แถบทุก
    // แถบอ่านช่วงวันที่ของตัวเองอยู่แล้ว
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxHeaderTextScale,
      child: ExcludeSemantics(child: _cells(t)),
    );
  }

  Widget _cells(AppTokens t) {
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: t.line)),
      ),
      child: SizedBox(
        height: _headHeight,
        child: Row(
          children: [
            for (var i = 0; i < window.dayCount; i++)
              _DayCell(
                date: window.start.add(Duration(days: i)),
                today: today,
                // ต้นหน้าต่างกับวันที่ 1 บอกเดือนแทนชื่อวัน ไม่งั้นเลื่อน
                // ข้ามเดือนแล้วไม่รู้ว่าเลขวันเป็นของเดือนไหน
                showMonth:
                    i == 0 || window.start.add(Duration(days: i)).day == 1,
              ),
          ],
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.today,
    required this.showMonth,
  });

  final DateTime date;
  final DateTime today;
  final bool showMonth;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final isToday = _sameDay(date, today);
    final base = _isWeekend(date) ? t.timelineWeekend : t.timelineDay;
    final label = showMonth ? thaiMonth(date) : thaiWeekdayShort(date);
    final labelStyle = text.labelSmall!.copyWith(
      height: 1.1,
      color: isToday ? t.timelineTodayInk : (showMonth ? t.ink : t.ink2),
      fontWeight: isToday || showMonth ? FontWeight.w700 : null,
    );
    final numberStyle = text.labelLarge!.copyWith(height: 1.1);

    return SizedBox(
      width: _dayWidth,
      height: _headHeight,
      child: ColoredBox(
        color: isToday ? Color.alphaBlend(t.timelineTodayFill, base) : base,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label, maxLines: 1, softWrap: false, style: labelStyle),
            const SizedBox(height: 1),
            if (isToday)
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: todayAccent.hex,
                ),
                child: Text(
                  '${date.day}',
                  style: numberStyle.copyWith(color: t.inkOnAccent),
                ),
              )
            else
              Text('${date.day}', style: numberStyle.copyWith(color: t.ink)),
          ],
        ),
      ),
    );
  }
}

/// ชิ้นของแถวแรกในการไล่ขึ้นตอนเข้าไทม์ไลน์ ต่อจากหัวข้อและตาราง
const _firstRowSlot = 2;

class _LabelColumn extends StatelessWidget {
  const _LabelColumn({
    required this.rows,
    required this.scrollController,
    required this.onOpenProject,
    required this.onOpenTask,
  });

  final List<_Row> rows;

  /// สกรอลล์แนวนอนของราง — คอลัมน์นี้อยู่นอกมัน จึงต้องส่งการลากไปให้เอง
  final ScrollController scrollController;
  final ValueChanged<Project> onOpenProject;
  final ValueChanged<Task> onOpenTask;

  /// ลากแนวนอนบนคอลัมน์ชื่อแล้วรางเลื่อนตาม
  ///
  /// ไม่ได้ทำเพื่อความสะดวกอย่างเดียว — ถ้าไม่มีตัวรับการลาก คอลัมน์นี้จะไม่มี
  /// อะไรมาแย่ง gesture กับ onTap เลย ผู้ใช้ที่ลากนิ้วไปข้างแล้วปล่อย จะโดน
  /// เด้งไป Space ทั้งที่ตั้งใจจะเลื่อนดูเฉย ๆ
  void _pan(DragUpdateDetails details) {
    if (!scrollController.hasClients) return;
    final target = scrollController.offset - details.delta.dx;
    scrollController.jumpTo(
      target.clamp(0.0, scrollController.position.maxScrollExtent),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // screen reader เลื่อนรางเองได้ ถ้าการลากนี้อยู่ใน semantics มันจะสร้าง
      // โหนดคลุมทั้งคอลัมน์ แล้วชื่อกล่องเข้าที่ไม่มีโหนดของตัวเองจะไปรวมอยู่
      // ในนั้น (เจอใน smoke)
      excludeFromSemantics: true,
      onHorizontalDragUpdate: _pan,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, row) in rows.indexed)
            EntranceItem(
              index: _firstRowSlot + index,
              child: switch (row.task) {
                final task? => _TaskLabel(
                  task: task,
                  onTap: () => onOpenTask(task),
                ),
                null => _GroupLabel(
                  project: row.project,
                  color: row.color,
                  onOpenProject: onOpenProject,
                ),
              },
            ),
        ],
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel({
    required this.project,
    required this.color,
    required this.onOpenProject,
  });

  /// `null` = กล่องเข้า
  final Project? project;
  final PaletteColor color;
  final ValueChanged<Project> onOpenProject;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final current = project;
    final border = current == null ? null : t.swatchBorderOf(color);

    final row = Container(
      height: _rowHeight,
      padding: const EdgeInsets.only(left: 14, right: 8),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color.hex,
              border: border == null ? null : Border.all(color: border),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              current?.name ?? inboxColor.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge!.copyWith(
                color: current == null ? t.ink2 : t.ink,
              ),
            ),
          ),
        ],
      ),
    );

    if (current == null) {
      return Semantics(
        container: true,
        label: inboxColor.name,
        excludeSemantics: true,
        child: row,
      );
    }

    void open() => onOpenProject(current);

    return Semantics(
      container: true,
      button: true,
      label: 'ดูงานของ ${current.name} ใน Space',
      onTap: open,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: open,
        child: row,
      ),
    );
  }
}

class _TaskLabel extends StatelessWidget {
  const _TaskLabel({required this.task, required this.onTap});

  final Task task;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      container: true,
      button: true,
      label: 'ดูงาน ${task.title} ใน Space',
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: _rowHeight,
          padding: const EdgeInsets.only(left: 34, right: 8),
          alignment: Alignment.centerLeft,
          child: Text(
            task.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall!.copyWith(
              color: task.done ? t.ink3 : t.ink,
              decoration: task.done ? TextDecoration.lineThrough : null,
              decorationColor: t.ink3,
            ),
          ),
        ),
      ),
    );
  }
}

class _Tracks extends StatelessWidget {
  const _Tracks({
    required this.rows,
    required this.window,
    required this.today,
  });

  final List<_Row> rows;
  final GanttWindow window;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final todayIndex = dateOnly(today).difference(window.start).inDays;
    final showToday = todayIndex >= 0 && todayIndex < window.dayCount;

    return Stack(
      children: [
        // ต้องยืดเต็มความสูงเอง ColoredBox ที่ไม่มีลูกจะสูงศูนย์แล้วไม่ถูกวาด
        Positioned.fill(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < window.dayCount; i++)
                SizedBox(
                  width: _dayWidth,
                  child: ColoredBox(
                    color: _isWeekend(window.start.add(Duration(days: i)))
                        ? t.timelineWeekend
                        : t.timelineDay,
                  ),
                ),
            ],
          ),
        ),
        if (showToday) ...[
          Positioned(
            top: 0,
            bottom: 0,
            left: todayIndex * _dayWidth,
            width: _dayWidth,
            child: ColoredBox(color: t.timelineTodayFill),
          ),
          Positioned(
            top: 0,
            bottom: 0,
            left: todayIndex * _dayWidth + _dayWidth / 2 - 1,
            width: 2,
            child: ColoredBox(color: t.timelineTodayInk),
          ),
        ],
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, (:project, :task, :color, :span))
                in rows.indexed)
              EntranceItem(
                index: _firstRowSlot + index,
                child: SizedBox(
                  height: _rowHeight,
                  child: span == null
                      ? null
                      : task != null
                      ? _TaskBar(
                          task: task,
                          span: span,
                          color: color,
                          today: today,
                        )
                      : _ProjectBand(
                          project: project!,
                          span: span,
                          color: color,
                          today: today,
                        ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// แถบจางของช่วงโปรเจกต์ บางกว่าแถบงาน ให้อ่านเป็นพื้นหลังของงานข้างใต้
class _ProjectBand extends StatelessWidget {
  const _ProjectBand({
    required this.project,
    required this.span,
    required this.color,
    required this.today,
  });

  final Project project;
  final GanttSpan span;
  final PaletteColor color;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final range = thaiRangeOfYear(
      project.startDate,
      project.endDate,
      today: today,
    );

    return Stack(
      children: [
        Positioned(
          left: span.offset * _dayWidth + _barInset,
          width: span.days * _dayWidth - _barInset * 2,
          top: (_rowHeight - _bandHeight) / 2,
          height: _bandHeight,
          // แถบไม่มีข้อความในตัว ช่วงวันที่สื่อด้วยความยาวอย่างเดียว
          // ซึ่ง screen reader มองไม่เห็น
          child: Semantics(
            container: true,
            label: 'ช่วงโปรเจกต์ ${project.name} $range',
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: t.timelineBandOf(color),
                border: Border.all(color: t.timelineBandEdgeOf(color)),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// งานที่ยังไม่เสร็จและเลยวันจบมาแล้ว
bool _isOverdue(Task task, DateTime today) =>
    !task.done &&
    dateStatus(task.startDate, task.endDate, today: today) ==
        DateStatus.overdue;

/// แถบทึบของงาน งานที่เสร็จเป็นเส้นประ ป้ายเลยกำหนดอยู่ชั้นเดียวกับชิป
/// (`_EdgeLayer`) เพราะต้องตามส่วนที่เห็นของแถบ
class _TaskBar extends StatelessWidget {
  const _TaskBar({
    required this.task,
    required this.span,
    required this.color,
    required this.today,
  });

  final Task task;
  final GanttSpan span;
  final PaletteColor color;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final range = thaiRangeOfYear(task.startDate, task.endDate, today: today);
    final edge = t.timelineBarEdgeOf(color);

    final bar = task.done
        ? DashedBorder(
            color: t.timelineDoneEdgeOf(color),
            radius: 8,
            child: const SizedBox.expand(),
          )
        : DecoratedBox(
            decoration: BoxDecoration(
              color: color.hex,
              border: edge == null ? null : Border.all(color: edge),
              borderRadius: BorderRadius.circular(8),
            ),
          );

    return Stack(
      children: [
        Positioned(
          left: span.offset * _dayWidth + _barInset,
          width: span.days * _dayWidth - _barInset * 2,
          top: (_rowHeight - _barHeight) / 2,
          height: _barHeight,
          child: Semantics(
            container: true,
            label: [
              task.title,
              ?range,
              if (task.done) 'เสร็จแล้ว',
              if (_isOverdue(task, today)) DateStatus.overdue.label,
            ].join(' '),
            excludeSemantics: true,
            child: bar,
          ),
        ),
      ],
    );
  }
}

/// ป้าย "เลยกำหนด" — บอกด้วยคำ ไม่ใช่สีอย่างเดียว พื้นเกือบดำแบบป้ายเลยกำหนด
/// บนพื้นทึบสีสดของ Today จึงอ่านออกบนแถบทุกสีและบนรางทั้งสองธีม
class _OverduePill extends StatelessWidget {
  const _OverduePill();

  static const _padding = EdgeInsets.symmetric(horizontal: 6, vertical: 1);

  static TextStyle _style(BuildContext context) => Theme.of(
    context,
  ).textTheme.labelSmall!.copyWith(fontWeight: FontWeight.w700, height: 1.2);

  static double widthOf(BuildContext context) =>
      singleLineWidth(context, DateStatus.overdue.label, _style(context)) +
      _padding.horizontal;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Container(
      padding: _padding,
      decoration: BoxDecoration(
        color: t.inkOnAccent,
        borderRadius: BorderRadius.circular(radiusChip),
      ),
      child: Text(
        DateStatus.overdue.label,
        maxLines: 1,
        softWrap: false,
        style: _style(context).copyWith(color: t.overdueOnInk),
      ),
    );
  }
}

/// ชั้นเหนือรางที่ค้างกับช่องมอง ไม่เลื่อนไปกับราง คำนวณใหม่ทุกครั้งที่ราง
/// เลื่อน มีสองอย่าง:
///
/// - ชิปวันที่ที่ขอบของแถวที่แถบงานหลุดจอทั้งแถบ แถบโผล่เข้ามาแม้แต่นิดเดียว
///   ชิปจะหายไป
/// - ป้าย "เลยกำหนด" ของแถบที่เห็นอยู่ วางท้ายส่วนที่เห็นของแถบ ไม่ใช่ท้าย
///   แถบเสมอ งานที่เลยกำหนดจบในอดีตจึงมักโผล่แค่ปลายที่ขอบซ้าย ถ้าป้ายติด
///   ท้ายแถบไว้เฉย ๆ จะถูกขอบจอตัดเหลือ "…กำหนด" (เจอใน smoke) ส่วนที่เห็น
///   แคบกว่าป้ายก็ต่อท้ายแถบบนรางแทน
class _EdgeLayer extends StatelessWidget {
  const _EdgeLayer({
    required this.rows,
    required this.offset,
    required this.viewport,
    required this.today,
    required this.onReveal,
  });

  final List<_Row> rows;

  /// ตำแหน่งที่รางเลื่อนไป และความกว้างของช่องมอง เป็นพิกเซล
  final double offset;
  final double viewport;
  final DateTime today;
  final void Function(GanttSpan span, GanttSide side) onReveal;

  @override
  Widget build(BuildContext context) {
    // แถบเว้นจากเส้นแบ่งวันอยู่ข้างละนิด ช่องวันที่โผล่มาแค่ส่วนที่เว้นไว้
    // ยังไม่เห็นตัวแถบ จึงหดช่องมองเข้าเท่ากันก่อนเทียบ
    final from = (offset + _barInset) / _dayWidth;
    final to = (offset + viewport - _barInset) / _dayWidth;
    final pillWidth = _OverduePill.widthOf(context);
    final children = <Widget>[];

    for (var i = 0; i < rows.length; i++) {
      final (:task, :span, :color, project: _) = rows[i];
      if (task == null || span == null) continue;
      final side = ganttOffscreen(span, from: from, to: to);
      if (side == null) {
        if (!_isOverdue(task, today)) continue;
        // ขอบของแถบเทียบกับขอบซ้ายของช่องมอง
        final barLeft = span.offset * _dayWidth + _barInset - offset;
        final barRight =
            (span.offset + span.days) * _dayWidth - _barInset - offset;
        final shownLeft = math.max(barLeft, 0);
        final shownRight = math.min(barRight, viewport);
        children.add(
          Positioned(
            top: i * _rowHeight,
            height: _rowHeight,
            left: shownRight - shownLeft >= pillWidth + _pillMargin * 2
                ? shownRight - _pillMargin - pillWidth
                : barRight + _pillMargin,
            // คำอยู่ในคำอ่านของแถบแล้ว
            child: const ExcludeSemantics(
              child: Align(widthFactor: 1, child: _OverduePill()),
            ),
          ),
        );
        continue;
      }
      children.add(
        Positioned(
          top: i * _rowHeight,
          height: _rowHeight,
          left: side == GanttSide.before ? _chipMargin : null,
          right: side == GanttSide.after ? _chipMargin : null,
          child: _EdgeChip(
            task: task,
            color: color,
            side: side,
            today: today,
            onTap: () => onReveal(span, side),
          ),
        ),
      );
    }

    return Stack(children: children);
  }
}

class _EdgeChip extends StatelessWidget {
  const _EdgeChip({
    required this.task,
    required this.color,
    required this.side,
    required this.today,
    required this.onTap,
  });

  final Task task;
  final PaletteColor color;
  final GanttSide side;
  final DateTime today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final ink = t.timelineChipInkOf(color);
    final before = side == GanttSide.before;
    // วันที่ฝั่งที่ใกล้ช่องมอง: แถบในอดีตบอกวันจบ แถบในอนาคตบอกวันเริ่ม
    final date = before
        ? task.endDate ?? task.startDate!
        : task.startDate ?? task.endDate!;
    final label = thaiDayOfYear(dateOnly(date), today: today);

    void tap() {
      hapticSelect(context);
      onTap();
    }

    return Semantics(
      container: true,
      button: true,
      label: 'เลื่อนไปดู ${task.title} $label',
      onTap: tap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        child: MinTapTarget(
          child: Container(
            padding: EdgeInsets.fromLTRB(before ? 4 : 8, 3, before ? 8 : 4, 3),
            decoration: BoxDecoration(
              color: t.sunk,
              borderRadius: BorderRadius.circular(radiusChip),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (before)
                  Icon(Icons.chevron_left_rounded, size: 16, color: ink),
                Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: Theme.of(context).textTheme.labelSmall!.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (!before)
                  Icon(Icons.chevron_right_rounded, size: 16, color: ink),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// คำอธิบายสัญลักษณ์ใต้ตาราง ตัวอย่างใช้สีของแถวแรกให้ตรงกับที่เห็นบนจอ
class _Legend extends StatelessWidget {
  const _Legend({required this.color});

  final PaletteColor color;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final barEdge = t.timelineBarEdgeOf(color);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Wrap(
        spacing: 16,
        runSpacing: 8,
        children: [
          _LegendItem(
            label: 'ช่วงโปรเจกต์',
            swatch: Container(
              width: 22,
              height: 10,
              decoration: BoxDecoration(
                color: t.timelineBandOf(color),
                border: Border.all(color: t.timelineBandEdgeOf(color)),
              ),
            ),
          ),
          _LegendItem(
            label: 'งาน',
            swatch: Container(
              width: 22,
              height: 10,
              decoration: BoxDecoration(
                color: color.hex,
                border: barEdge == null ? null : Border.all(color: barEdge),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          _LegendItem(
            label: 'เสร็จแล้ว',
            swatch: DashedBorder(
              color: t.timelineDoneEdgeOf(color),
              radius: 4,
              child: const SizedBox(width: 22, height: 10),
            ),
          ),
          _LegendItem(
            label: 'วันนี้',
            swatch: Container(width: 2, height: 12, color: t.timelineTodayInk),
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.label, required this.swatch});

  final String label;
  final Widget swatch;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(child: swatch),
        const SizedBox(width: 6),
        Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: Theme.of(context).textTheme.bodySmall!.copyWith(color: t.ink2),
        ),
      ],
    );
  }
}

bool _isWeekend(DateTime date) =>
    date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
