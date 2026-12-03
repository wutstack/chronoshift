import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/domain/task_grouping.dart';
import 'package:chronoshifts/features/time/domain/gantt.dart';
import 'package:flutter/material.dart';

/// ขนาดจากดีไซน์ — หนึ่งวันกว้างเท่านี้ คอลัมน์ชื่อกว้างเท่านี้
const _dayWidth = 36.0;
const _labelWidth = 142.0;
const _rowHeight = 48.0;
const _headHeight = 44.0;

/// ระยะที่เผื่อไว้ทางซ้ายของวันนี้ตอนเลื่อนจอมาให้ตอนเปิด
const _todayLeadIn = 120.0;

/// ไทม์ไลน์ Gantt: คอลัมน์ชื่อค้างซ้าย หัวตารางวันค้างบน
///
/// ค้างได้ด้วยการวางให้ถูกชั้น ไม่ได้ใช้ลูกเล่นอะไร — คอลัมน์ชื่ออยู่ในสกรอลล์
/// แนวตั้งแต่อยู่นอกแนวนอน หัวตารางอยู่ในแนวนอนแต่อยู่นอกแนวตั้ง
/// สกรอลล์แนวนอนสองอันจึงต้องวิ่งตามกัน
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
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToToday());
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
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToToday());
    }
  }

  /// เปิดมาต้องเห็นวันนี้เลย ไม่ใช่เห็นขอบซ้ายที่อาจเป็นเมื่อสองเดือนก่อน
  void _scrollToToday() {
    if (!mounted || !_bodyHorizontal.hasClients) return;
    final window = _window();
    final index = dateOnly(widget.today).difference(window.start).inDays;
    // เผื่อที่ทางซ้ายของวันนี้ไว้บ้าง จะได้เห็นว่าอะไรเพิ่งผ่านไป
    final target = index * _dayWidth - _todayLeadIn;
    _bodyHorizontal.jumpTo(
      target.clamp(0, _bodyHorizontal.position.maxScrollExtent),
    );
  }

  GanttWindow _window() => ganttWindow(
    projects: widget.projects,
    tasks: widget.tasks,
    today: widget.today,
  );

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final window = _window();
    final groups = ganttGroups(
      projects: widget.projects,
      tasks: widget.tasks,
    );
    final trackWidth = window.dayCount * _dayWidth;
    final rowCount = groups.fold(0, (sum, g) => sum + 1 + g.tasks.length);
    _todayCenter =
        dateOnly(widget.today).difference(window.start).inDays * _dayWidth +
        _dayWidth / 2;

    return Stack(
      children: [
        Column(
          children: [
            Row(
              children: [
                const _CornerCell(width: _labelWidth),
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
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 132),
                child: SizedBox(
                  height: rowCount * _rowHeight,
                  child: Row(
                    children: [
                      // เส้นคั่นเป็น border ข้างในความกว้าง _labelWidth เหมือน
                      // _CornerCell เป๊ะ ๆ ถ้าเอา Container(width: 1) มาคั่น
                      // ข้างนอก ช่องวันของหัวตารางกับของรางจะเหลื่อมกันหนึ่ง
                      // พิกเซล และ maxScrollExtent สองฝั่งจะไม่เท่ากันด้วย
                      Container(
                        width: _labelWidth,
                        decoration: BoxDecoration(
                          border: Border(right: BorderSide(color: t.line)),
                        ),
                        child: _LabelColumn(
                          groups: groups,
                          scrollController: _bodyHorizontal,
                          onOpenProject: widget.onOpenProject,
                          onOpenTask: widget.onOpenTask,
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          controller: _bodyHorizontal,
                          child: SizedBox(
                            width: trackWidth,
                            child: _Tracks(
                              groups: groups,
                              window: window,
                              today: widget.today,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_todayOffscreen)
          Positioned(
            top: _headHeight + 4,
            right: 8,
            child: _BackToTodayChip(onTap: _scrollToToday),
          ),
      ],
    );
  }
}

/// ปุ่มลอยพากลับมาวันนี้ โผล่เฉพาะตอนวันนี้เลื่อนหลุดจอไปแล้ว
class _BackToTodayChip extends StatelessWidget {
  const _BackToTodayChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    void tap() {
      hapticSelect(context);
      onTap();
    }

    return Semantics(
      button: true,
      label: 'เลื่อนกลับไปวันนี้',
      onTap: tap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        child: MinTapTarget(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: timeAccent.deep,
              borderRadius: BorderRadius.circular(radiusChip),
              boxShadow: t.shadowRaise,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.today_rounded, size: 14, color: t.inkOnAccent),
                const SizedBox(width: 5),
                Text(
                  'ไปวันนี้',
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall!.copyWith(color: t.inkOnAccent),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CornerCell extends StatelessWidget {
  const _CornerCell({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Container(
      width: width,
      height: _headHeight,
      padding: const EdgeInsets.only(left: 14),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: t.surface,
        border: Border(
          right: BorderSide(color: t.line),
          bottom: BorderSide(color: t.line),
        ),
      ),
      child: Text(
        'โปรเจกต์ / งาน',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(
          context,
        ).textTheme.labelMedium!.copyWith(color: t.ink2),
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

    // ช่องวันกว้างคงที่เพื่อให้ตรงกับแถบข้างล่าง ขยายตัวอักษรเกินนี้จะล้นช่อง
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: Container(
        height: _headHeight,
        decoration: BoxDecoration(
          color: t.surface,
          border: Border(bottom: BorderSide(color: t.line)),
        ),
        child: Row(
          children: [
            for (var i = 0; i < window.dayCount; i++)
              _DayCell(
                date: window.start.add(Duration(days: i)),
                today: today,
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
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    final isToday = _sameDay(date, today);
    final weekend = _isWeekend(date);

    return SizedBox(
      width: _dayWidth,
      height: _headHeight,
      child: ColoredBox(
        color: weekend ? tokens.inset : tokens.surface,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (showMonth)
              Positioned(
                top: 4,
                left: 4,
                child: Text(
                  thaiMonth(date),
                  style: text.labelSmall!.copyWith(color: tokens.ink2),
                ),
              ),
            // ช่องที่มีชื่อเดือนดันเลขวันลง ไม่ให้สองอย่างซ้อนกันในช่องเตี้ย ๆ
            Padding(
              padding: EdgeInsets.only(top: showMonth ? 14 : 0),
              child: isToday
                  ? Container(
                      width: 23,
                      height: 23,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: timeAccent.deep,
                      ),
                      child: Text(
                        '${date.day}',
                        style: text.labelMedium!.copyWith(
                          color: tokens.inkOnAccent,
                        ),
                      ),
                    )
                  : Text(
                      '${date.day}',
                      style: text.labelMedium!.copyWith(
                        color: tokens.ink2,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LabelColumn extends StatelessWidget {
  const _LabelColumn({
    required this.groups,
    required this.scrollController,
    required this.onOpenProject,
    required this.onOpenTask,
  });

  final List<TaskGroup> groups;

  /// สกรอลล์แนวนอนของราง — คอลัมน์นี้อยู่นอกมัน จึงต้องส่งการลากไปให้เอง
  final ScrollController scrollController;
  final ValueChanged<Project> onOpenProject;
  final ValueChanged<Task> onOpenTask;

  /// ลากแนวนอนบนคอลัมน์ชื่อแล้วรางเลื่อนตาม
  ///
  /// ไม่ได้ทำเพื่อความสะดวกอย่างเดียว — ถ้าไม่มีตัวรับการลาง คอลัมน์นี้จะไม่มี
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
      onHorizontalDragUpdate: _pan,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final group in groups) ...[
            _GroupLabel(group: group, onOpenProject: onOpenProject),
            for (final task in group.tasks)
              _TaskLabel(task: task, onTap: () => onOpenTask(task)),
          ],
        ],
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel({required this.group, required this.onOpenProject});

  final TaskGroup group;
  final ValueChanged<Project> onOpenProject;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final project = group.project;

    final row = Container(
      height: _rowHeight,
      padding: const EdgeInsets.only(left: 14, right: 8),
      color: t.inset,
      child: Row(
        children: [
          if (project == null)
            Icon(Icons.inbox_outlined, size: 14, color: inboxColor.hex)
          else
            ProjectDot(color: paletteColorOf(project.color)),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              project?.name ?? 'กล่องเข้า',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ),
        ],
      ),
    );

    if (project == null) return row;

    return Semantics(
      button: true,
      label: 'ดูงานของ ${project.name} ใน Space',
      child: GestureDetector(
        onTap: () => onOpenProject(project),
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
    final tokens = context.tokens;

    return Semantics(
      button: true,
      label: 'ดูงาน ${task.title} ใน Space',
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: _rowHeight,
          padding: const EdgeInsets.only(left: 30, right: 8),
          alignment: Alignment.centerLeft,
          child: Text(
            task.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium!.copyWith(
              color: tokens.ink2,
              decoration: task.done ? TextDecoration.lineThrough : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _Tracks extends StatelessWidget {
  const _Tracks({
    required this.groups,
    required this.window,
    required this.today,
  });

  final List<TaskGroup> groups;
  final GanttWindow window;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final todayIndex = dateOnly(today).difference(window.start).inDays;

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
                        ? t.inset
                        : t.surface,
                  ),
                ),
            ],
          ),
        ),
        if (todayIndex >= 0 && todayIndex < window.dayCount)
          Positioned(
            top: 0,
            bottom: 0,
            left: todayIndex * _dayWidth + _dayWidth / 2 - 1,
            width: 2,
            child: ColoredBox(color: timeAccent.hex.withValues(alpha: 0.85)),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final group in groups) ...[
              _TrackRow(
                span: group.project == null
                    ? null
                    : ganttSpan(
                        group.project!.startDate,
                        group.project!.endDate,
                        window.start,
                      ),
                color: group.project == null
                    ? inboxColor
                    : paletteColorOf(group.project!.color),
                faint: true,
                // แถบโปรเจกต์ไม่มีข้อความในตัว ช่วงวันที่ของมันจึงสื่อด้วยความ
                // ยาวของแถบอย่างเดียว ซึ่ง screen reader มองไม่เห็น
                semanticLabel: group.project == null
                    ? null
                    : thaiRange(
                        group.project!.startDate,
                        group.project!.endDate,
                      ),
              ),
              for (final task in group.tasks)
                _TrackRow(
                  span: ganttSpan(task.startDate, task.endDate, window.start),
                  color: group.project == null
                      ? inboxColor
                      : paletteColorOf(group.project!.color),
                  label: thaiRange(task.startDate, task.endDate),
                  done: task.done,
                ),
            ],
          ],
        ),
      ],
    );
  }
}

class _TrackRow extends StatelessWidget {
  const _TrackRow({
    required this.span,
    required this.color,
    this.label,
    this.semanticLabel,
    this.faint = false,
    this.done = false,
  });

  final GanttSpan? span;
  final PaletteColor color;
  final String? label;

  /// ข้อความให้ screen reader เมื่อแถบไม่มีตัวอักษรของตัวเอง
  final String? semanticLabel;

  /// แถบของโปรเจกต์ใช้สีจาง แถบของงานใช้สีเข้ม
  final bool faint;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final current = span;
    if (current == null) return const SizedBox(height: _rowHeight);

    final t = context.tokens;
    // แถบวันเดียวกว้างไม่พอ วันที่จะถูกตัดกลางตัวอักษร ความยาวแถบบอกอยู่แล้ว
    final visibleLabel = current.days > 1 ? label : null;

    return SizedBox(
      height: _rowHeight,
      child: Stack(
        children: [
          Positioned(
            left: current.offset * _dayWidth + 3,
            width: current.days * _dayWidth - 6,
            top: 6,
            height: _rowHeight - 12,
            child: Semantics(
              label: semanticLabel ?? (visibleLabel == null ? label : null),
              container: semanticLabel != null || visibleLabel == null,
              child: Container(
                padding: const EdgeInsets.only(left: 8),
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(
                  // งานเสร็จแล้วใช้พื้นอ่อน
                  // แทนการหรี่ทั้งแถบจนตัวอักษรอ่านไม่ออก
                  color: faint || done ? t.surfaceOf(color) : color.hex,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: visibleLabel == null
                    ? null
                    : Text(
                        visibleLabel,
                        maxLines: 1,
                        overflow: TextOverflow.fade,
                        softWrap: false,
                        style: Theme.of(context).textTheme.labelSmall!.copyWith(
                          color: done ? t.inkOf(color) : t.inkOnFill(color.hex),
                          decoration: done ? TextDecoration.lineThrough : null,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

bool _isWeekend(DateTime date) =>
    date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
