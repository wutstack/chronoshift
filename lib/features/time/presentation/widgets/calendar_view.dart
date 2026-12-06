import 'package:chronoshifts/core/domain/calendar_month.dart';
import 'package:chronoshifts/core/domain/day_time.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/utils/thai_money_format.dart';
import 'package:chronoshifts/core/widgets/page_enter.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart';
import 'package:chronoshifts/core/widgets/round_icon_button.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/presentation/sub_category_style.dart';
import 'package:chronoshifts/features/time/domain/calendar.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/presentation/event_kind_style.dart';
import 'package:chronoshifts/features/time/presentation/widgets/week_strip.dart';
import 'package:flutter/material.dart';

/// หัวเดือนและตารางขยายตัวอักษรได้ไม่เกินนี้ เหมือนหัวข้อและแถบสัปดาห์ของ
/// วันนี้/นัดหมาย — ขยายต่อแล้วเลขวันสองหลักไม่พอช่องบนจอ 320
const _maxGridTextScale = 1.3;

/// มุมมองปฏิทินรายเดือนของ Time: หัวเดือน ตารางที่บอกว่าแต่ละวันมีอะไร
/// คำอธิบายสัญลักษณ์ แล้วรายการของวันที่เลือก
///
/// ทั้งหน้าเลื่อนไปด้วยกัน ไม่ตรึงตาราง เพราะตารางสูงเกือบครึ่งจอ จอเตี้ยตรึง
/// ไว้แล้วจะเหลือที่ให้รายการไม่กี่บรรทัด
class CalendarView extends StatelessWidget {
  const CalendarView({
    required this.month,
    required this.monthEvents,
    required this.date,
    required this.dayEvents,
    required this.projects,
    required this.tasks,
    required this.subscriptions,
    required this.showCharges,
    required this.now,
    required this.onShiftMonth,
    required this.onSelectDate,
    required this.onOpenEvent,
    required this.onOpenTask,
    required this.onOpenSubscription,
    super.key,
  });

  /// วันที่ 1 ของเดือนที่เปิดอยู่
  final DateTime month;

  /// นัดของ [month] `null` = ยังไม่ได้ข้อมูลมา ตารางยังไม่มีเครื่องหมายนัด
  final List<Event>? monthEvents;

  /// วันที่ที่เลือก — ชุดเดียวกับวันนี้/นัดหมาย อาจอยู่นอก [month] ได้ถ้า
  /// ผู้ใช้เลื่อนไปดูเดือนอื่น
  final DateTime date;

  /// นัดชุดใดก็ได้ที่มีนัดของ [date] ครบ `null` = ยังไม่ได้ข้อมูลมา
  /// รายการของวันยังไม่ขึ้น จะได้ไม่บอกว่าว่างแวบหนึ่งก่อนนัดโผล่มา
  final List<Event>? dayEvents;

  final List<Project> projects;
  final List<Task> tasks;
  final List<Subscription> subscriptions;

  /// `false` = ผู้ใช้ซ่อน Sub ไม่มีอะไรเกี่ยวกับวันตัดเงินบนจอนี้
  final bool showCharges;

  /// ตอนนี้ — รับมาจากข้างนอกให้เชื่อนาฬิกาตัวเดียวกับหน้าอื่นและเทสต์ตรึงได้
  final DateTime now;

  /// เลื่อนเดือนไปเท่านี้ บวก = ถัดไป ลบ = ก่อนหน้า
  final ValueChanged<int> onShiftMonth;
  final ValueChanged<DateTime> onSelectDate;
  final ValueChanged<Event> onOpenEvent;
  final ValueChanged<Task> onOpenTask;
  final ValueChanged<Subscription> onOpenSubscription;

  @override
  Widget build(BuildContext context) {
    final today = dateOnly(now);
    final charged = showCharges ? subscriptions : const <Subscription>[];
    final marks = monthMarks(
      month: month,
      tasks: tasks,
      events: monthEvents ?? const [],
      subscriptions: charged,
    );
    final events = dayEvents;

    // ไม่ใช่ ListView หน้านี้เป็นหลายส่วนต่างชนิดกัน ไม่ใช่รายการ ListView
    // ทำให้ TalkBack อ่านหัวเดือนว่า "1 of 7. In list. 7 items" (เจอใน smoke)
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 132),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _MonthHeading(month: month, onShiftMonth: onShiftMonth),
          const SizedBox(height: 12),
          PageEnter(
            trigger: month,
            child: _MonthGrid(
              // ช่องของเดือนใหม่เป็นช่องใหม่ทั้งหมด ไม่งั้นช่องที่ตำแหน่งเดียว
              // กับวันที่เลือกของเดือนเดิมจะค่อย ๆ จางสีที่เลือกออกบนวันของ
              // เดือนใหม่ (เจอใน smoke)
              key: ValueKey(month),
              month: month,
              today: today,
              selected: date,
              marks: marks,
              onSelectDate: onSelectDate,
            ),
          ),
          const SizedBox(height: 14),
          _Legend(showCharges: showCharges),
          const SizedBox(height: 22),
          if (events != null)
            PageEnter(
              trigger: date,
              child: _DayList(
                date: date,
                today: today,
                items: calendarDayItems(
                  date: date,
                  tasks: tasks,
                  events: events,
                  subscriptions: charged,
                ),
                projects: projects,
                showCharges: showCharges,
                onOpenEvent: onOpenEvent,
                onOpenTask: onOpenTask,
                onOpenSubscription: onOpenSubscription,
              ),
            ),
        ],
      ),
    );
  }
}

/// หัวข้อ "ธันวาคม 2569" กับปุ่ม ‹ › เปลี่ยนเดือน
class _MonthHeading extends StatelessWidget {
  const _MonthHeading({required this.month, required this.onShiftMonth});

  final DateTime month;
  final ValueChanged<int> onShiftMonth;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final title = thaiMonthYear(month);

    void shift(int months) {
      hapticSelect(context);
      onShiftMonth(months);
    }

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxGridTextScale,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              container: true,
              header: true,
              headingLevel: 1,
              // เปลี่ยนเดือนแล้ว screen reader อ่านเดือนใหม่ให้เอง
              liveRegion: true,
              label: title,
              excludeSemantics: true,
              // ย่อเฉพาะเท่าที่จำเป็น "พฤศจิกายน 2569" จะได้ไม่หักกลางคำบน
              // จอ 320 ตัวอักษร 1.3 เท่า
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  title,
                  maxLines: 1,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          RoundIconButton(
            icon: Icons.chevron_left_rounded,
            label: 'เดือนก่อนหน้า',
            fill: t.raised,
            border: t.raisedBorder,
            onTap: () => shift(-1),
          ),
          const SizedBox(width: 4),
          RoundIconButton(
            icon: Icons.chevron_right_rounded,
            label: 'เดือนถัดไป',
            fill: t.raised,
            border: t.raisedBorder,
            onTap: () => shift(1),
          ),
        ],
      ),
    );
  }
}

/// ตารางเดือนเจ็ดคอลัมน์เริ่มวันจันทร์ วันนอกเดือนเป็นเลขจางที่แตะไม่ได้
class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.today,
    required this.selected,
    required this.marks,
    required this.onSelectDate,
    super.key,
  });

  final DateTime month;
  final DateTime today;
  final DateTime selected;
  final Map<DateTime, DayMarks> marks;
  final ValueChanged<DateTime> onSelectDate;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final cells = monthGrid(month);
    final leading = DateTime(month.year, month.month).weekday - 1;
    // ช่องก่อนวันที่ 1 และหลังวันสุดท้ายคือวันของเดือนข้าง ๆ
    DateTime dayAt(int index) =>
        DateTime(month.year, month.month, 1 - leading + index);
    final weekdayStyle = Theme.of(
      context,
    ).textTheme.bodySmall!.copyWith(color: t.ink3, fontWeight: FontWeight.w600);

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxGridTextScale,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: BorderRadius.circular(radiusTile),
          boxShadow: t.shadowCard,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
          child: Column(
            children: [
              // ชื่อวันอยู่ในคำอ่านของแต่ละวันแล้ว หัวคอลัมน์ไม่ต้องอ่านซ้ำ
              ExcludeSemantics(
                child: Row(
                  children: [
                    for (
                      var column = 0;
                      column < DateTime.daysPerWeek;
                      column++
                    )
                      Expanded(
                        child: Text(
                          thaiWeekdayNarrow(dayAt(column)),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          style: weekdayStyle,
                        ),
                      ),
                  ],
                ),
              ),
              // เว้นที่ให้ป้าย "!" ของแถวแรกที่ยื่นเหนือมุมช่อง
              const SizedBox(height: 8),
              for (var row = 0; row < cells.length; row += DateTime.daysPerWeek)
                Row(
                  children: [
                    for (
                      var index = row;
                      index < row + DateTime.daysPerWeek;
                      index++
                    )
                      Expanded(
                        child: _DayCell(
                          day: cells[index] ?? dayAt(index),
                          inMonth: cells[index] != null,
                          selected: cells[index] == selected,
                          isToday: cells[index] == today,
                          marks: marks[cells[index]] ?? noMarks,
                          onTap: () {
                            final day = cells[index];
                            if (day == null || day == selected) return;
                            hapticSelect(context);
                            onSelectDate(day);
                          },
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ช่องวันหนึ่งช่อง: เลขวัน แถวเครื่องหมาย และป้าย "!" ที่มุมเมื่อมีนัดชน
///
/// เป้าแตะกว้างเต็มหนึ่งในเจ็ดของตาราง ระยะห่างระหว่างช่องอยู่ในช่องเอง
class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.inMonth,
    required this.selected,
    required this.isToday,
    required this.marks,
    required this.onTap,
  });

  final DateTime day;
  final bool inMonth;
  final bool selected;
  final bool isToday;
  final DayMarks marks;
  final VoidCallback onTap;

  static const height = 54.0;
  static const _radius = 16.0;
  static const _gap = 4.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final duration = context.motion(motionNav);
    final markInk = selected ? t.inkOnAccent : null;
    final numberStyle = Theme.of(context).textTheme.titleSmall!.copyWith(
      color: !inMonth
          ? t.ink3
          : selected
          ? t.inkOnAccent
          : t.ink,
      fontWeight: !inMonth
          ? FontWeight.w500
          : selected
          ? FontWeight.w800
          : FontWeight.w700,
      height: 1.1,
    );

    final cell = Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedContainer(
          duration: duration,
          curve: curveNavFill,
          height: height,
          margin: const EdgeInsets.symmetric(horizontal: _gap / 2, vertical: 2),
          decoration: BoxDecoration(
            color: selected ? timeAccent.hex : null,
            // วันนี้ที่ไม่ได้เลือกมีวงสี Today ถ้าเลือกอยู่ หัวรายการบอกแทน
            border: isToday && !selected
                ? Border.all(color: t.accentInk(todayAccent), width: 2)
                : null,
            borderRadius: BorderRadius.circular(_radius),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('${day.day}', maxLines: 1, style: numberStyle),
              const SizedBox(height: 5),
              SizedBox(
                height: _Mark.size,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 3,
                  children: [
                    if (marks.dueTask) _Mark.task(color: markInk),
                    if (marks.event) _Mark.event(color: markInk),
                    if (marks.charge) _Mark.charge(color: markInk),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (marks.conflict)
          // ยื่นออกนอกมุมช่องเข้าไปในช่องว่าง ช่องแคบจะได้ไม่บังเลขวัน
          Positioned(
            top: -6,
            right: _gap / 2 - 7,
            child: ConflictMark(ring: t.surface),
          ),
      ],
    );

    // วันของเดือนข้าง ๆ เป็นแค่ภาพบอกตำแหน่ง ไม่มีข้อมูลและแตะไม่ได้
    if (!inMonth) return ExcludeSemantics(child: cell);

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: [
        thaiSpokenDate(day),
        if (isToday) 'วันนี้',
        if (marks.dueTask) 'มีงานครบกำหนด',
        if (marks.event) 'มีนัดหมาย',
        if (marks.charge) 'มีวันตัดเงิน',
        if (marks.conflict) 'มีนัดชนกัน',
      ].join(' '),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ExcludeSemantics(child: cell),
      ),
    );
  }
}

/// เครื่องหมายบนช่องวัน ต่างกันทั้งรูปร่างและสี: สี่เหลี่ยมมุมมน = งาน
/// วงกลม = นัด แถบสั้น = ตัดเงิน
class _Mark extends StatelessWidget {
  const _Mark.task({this.color, this.scale = 1})
    : _accent = spaceAccent,
      _width = size,
      _height = size,
      _circle = false;

  const _Mark.event({this.color, this.scale = 1})
    : _accent = timeAccent,
      _width = size,
      _height = size,
      _circle = true;

  const _Mark.charge({this.color, this.scale = 1})
    : _accent = subAccent,
      _width = 10,
      _height = 4,
      _circle = false;

  /// ไม่ส่ง = สีของชนิดที่อ่านออกบนพื้นของธีม
  final Color? color;

  /// คำอธิบายสัญลักษณ์ใช้ตัวที่ใหญ่กว่าในช่องนิดหนึ่ง
  final double scale;

  final PaletteColor _accent;
  final double _width;
  final double _height;
  final bool _circle;

  static const size = 6.0;

  @override
  Widget build(BuildContext context) {
    final fill = color ?? context.tokens.accentInk(_accent);

    return Container(
      width: _width * scale,
      height: _height * scale,
      decoration: BoxDecoration(
        color: fill,
        shape: _circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: _circle ? null : BorderRadius.circular(2 * scale),
      ),
    );
  }
}

/// คำอธิบายสัญลักษณ์ใต้ตาราง
class _Legend extends StatelessWidget {
  const _Legend({required this.showCharges});

  final bool showCharges;

  static const double _scale = 4 / 3;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        const _LegendItem(
          label: 'งานครบกำหนด',
          swatch: _Mark.task(scale: _scale),
        ),
        const _LegendItem(
          label: 'นัดหมาย',
          swatch: _Mark.event(scale: _scale),
        ),
        if (showCharges)
          const _LegendItem(
            label: 'ตัดเงิน',
            swatch: _Mark.charge(scale: _scale),
          ),
        _LegendItem(
          label: 'นัดชนกัน',
          swatch: ConflictMark(ring: t.bg),
        ),
      ],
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

/// หัวข้อวันที่เลือกกับทุกอย่างของวันนั้น: นัด งาน แล้วบริการ
class _DayList extends StatelessWidget {
  const _DayList({
    required this.date,
    required this.today,
    required this.items,
    required this.projects,
    required this.showCharges,
    required this.onOpenEvent,
    required this.onOpenTask,
    required this.onOpenSubscription,
  });

  final DateTime date;
  final DateTime today;
  final CalendarDayItems items;
  final List<Project> projects;
  final bool showCharges;
  final ValueChanged<Event> onOpenEvent;
  final ValueChanged<Task> onOpenTask;
  final ValueChanged<Subscription> onOpenSubscription;

  static const _rowGap = 8.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final isToday = date == today;
    final empty =
        items.events.isEmpty && items.tasks.isEmpty && items.charges.isEmpty;
    final rows = [
      for (final item in items.events)
        _EventRow(
          key: ValueKey('event-${item.event.id}'),
          item: item,
          project: _projectOf(item.event.projectId),
          onTap: () => onOpenEvent(item.event),
        ),
      for (final task in items.tasks)
        _TaskRow(
          key: ValueKey('task-${task.id}'),
          task: task,
          project: _projectOf(task.projectId),
          isToday: isToday,
          onTap: () => onOpenTask(task),
        ),
      for (final subscription in items.charges)
        _ChargeRow(
          key: ValueKey('charge-${subscription.id}'),
          subscription: subscription,
          isToday: isToday,
          onTap: () => onOpenSubscription(subscription),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          header: true,
          headingLevel: 2,
          label: [thaiSpokenDate(date), if (isToday) 'วันนี้'].join(' '),
          excludeSemantics: true,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
            child: Text(
              [
                '${thaiWeekdayName(date)} ${thaiDayOfYear(date, today: today)}',
                if (isToday) 'วันนี้',
              ].join(' · '),
              style: text.headlineSmall,
            ),
          ),
        ),
        if (empty)
          _RowCard(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Text(
                showCharges
                    ? 'ไม่มีงาน นัดหมาย หรือวันตัดเงินในวันนี้'
                    : 'ไม่มีงานหรือนัดหมายในวันนี้',
                style: text.bodyMedium!.copyWith(color: t.ink2),
              ),
            ),
          )
        else
          for (final (index, row) in rows.indexed)
            Padding(
              key: row.key,
              padding: EdgeInsets.only(top: index == 0 ? 0 : _rowGap),
              child: row,
            ),
      ],
    );
  }

  ({PaletteColor color, String name}) _projectOf(String? projectId) {
    for (final project in projects) {
      if (project.id == projectId) {
        return (color: paletteColorOf(project.color), name: project.name);
      }
    }
    return (color: inboxColor, name: inboxColor.name);
  }
}

/// การ์ดหนึ่งใบของรายการ แตะแล้วเปิดฟอร์มแก้ไขของชนิดนั้น
///
/// ข้อความทั้งใบรวมเป็นปุ่มเดียวให้ screen reader อ่านต่อกัน
class _RowCard extends StatelessWidget {
  const _RowCard({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shape = BorderRadius.circular(radiusCard);
    final tap = onTap;

    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: shape, boxShadow: t.shadowCard),
      child: Material(
        color: t.surface,
        borderRadius: shape,
        clipBehavior: Clip.antiAlias,
        child: tap == null
            ? child
            : Semantics(
                // โหนดของตัวเอง ไม่งั้นวันที่มีแถวเดียว แถวจะรวมเข้ากับโหนดของ
                // ทั้งรายการ กรอบของ TalkBack คลุมหัวรายการไปด้วย (เจอใน smoke)
                container: true,
                button: true,
                child: InkWell(
                  onTap: () {
                    hapticSelect(context);
                    tap();
                  },
                  child: child,
                ),
              ),
      ),
    );
  }
}

/// นัดหนึ่งนัด: แถบสีโปรเจกต์ เวลา ชื่อ ประเภทกับโปรเจกต์ และ "ชนกับ …"
class _EventRow extends StatelessWidget {
  const _EventRow({
    required this.item,
    required this.project,
    required this.onTap,
    super.key,
  });

  final CalendarEvent item;
  final ({PaletteColor color, String name}) project;
  final VoidCallback onTap;

  /// ชื่อนัดแคบกว่านี้ (ที่ตัวอักษรปกติ) ให้ยกเวลาขึ้นไปไว้เหนือชื่อ
  /// ไม่งั้นคำไทยหักกลางคำ — เกณฑ์เดียวกับรายการนัดของ Today
  static const _minTitleWidth = 180.0;
  static const _gap = 12.0;
  static const _barWidth = 4.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final event = item.event;
    final metaStyle = text.labelSmall!.copyWith(color: t.ink2);
    final timeStyle = text.titleSmall!;
    final finishStyle = text.labelMedium!.copyWith(color: t.ink2);
    final start = Text(formatDayTime(event.start), style: timeStyle);
    final finish = Text(formatDayTime(event.end), style: finishStyle);

    final details = [
      Text(
        event.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: text.bodyLarge!.copyWith(fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 4),
      // ทีละชิ้น จอแคบจะได้ขึ้นบรรทัดใหม่ทั้งชิ้น ไม่หักคำไทยกลางคำ
      Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ไอคอนไม่ได้แทนคำ ประเภทอ่านจากข้อความข้างกัน
              Icon(event.kind.icon, size: 13, color: t.ink2),
              const SizedBox(width: 4),
              Text(event.kind.label, style: metaStyle),
            ],
          ),
          Text(project.name, style: metaStyle),
        ],
      ),
      if (item.conflicts.isNotEmpty) ...[
        const SizedBox(height: 6),
        _ConflictLine(conflicts: item.conflicts),
      ],
    ];

    return _RowCard(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // วัดจากข้อความจริง ตัวเลขเวลาจะได้ไม่หักลงบรรทัดใหม่
            final timeWidth = singleLineWidth(context, '00:00', timeStyle);
            final stacked =
                constraints.maxWidth - _barWidth - timeWidth - _gap * 2 <
                scaledLength(context, _minTitleWidth);

            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: _barWidth,
                    decoration: BoxDecoration(
                      color: t.inkOf(project.color),
                      borderRadius: BorderRadius.circular(radiusChip),
                    ),
                  ),
                  const SizedBox(width: _gap),
                  if (!stacked) ...[
                    SizedBox(
                      width: timeWidth,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [start, finish],
                      ),
                    ),
                    const SizedBox(width: _gap),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (stacked)
                          Wrap(
                            spacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              start,
                              Text('–', style: finishStyle),
                              finish,
                            ],
                          ),
                        ...details,
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// "ชนกับ “A”" หรือ "ชนกับ “A” และ “B”" พร้อมไอคอน ไม่สื่อด้วยสีอย่างเดียว
class _ConflictLine extends StatelessWidget {
  const _ConflictLine({required this.conflicts});

  final List<Event> conflicts;

  @override
  Widget build(BuildContext context) {
    final ink = context.tokens.statusOverdueFg;
    final titles = [for (final other in conflicts) '“${other.title}”'];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(Icons.warning_amber_rounded, size: 15, color: ink),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            'ชนกับ ${titles.join(' และ ')}',
            style: Theme.of(
              context,
            ).textTheme.labelMedium!.copyWith(color: ink),
          ),
        ),
      ],
    );
  }
}

/// งานที่ครบกำหนดวันนั้น — สี่เหลี่ยมสีโปรเจกต์มีธง ไม่ใช่ช่องติ๊กเปล่า
/// เพราะแตะแล้วเปิดฟอร์ม มุมมองใน Time ไม่ติ๊กงาน (ticket 06)
class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.task,
    required this.project,
    required this.isToday,
    required this.onTap,
    super.key,
  });

  final Task task;
  final ({PaletteColor color, String name}) project;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;

    return _RowCard(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Row(
          children: [
            ExcludeSemantics(
              child: _Tile(
                fill: t.surfaceOf(project.color),
                child: Icon(
                  Icons.flag_rounded,
                  size: 16,
                  color: t.inkOf(project.color),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyLarge!.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    [
                      'งาน',
                      project.name,
                      if (isToday) 'ครบกำหนดวันนี้' else 'ครบกำหนด',
                    ].join(' · '),
                    style: text.labelSmall!.copyWith(color: t.ink2),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// บริการที่ตัดเงินวันนั้น: ตัวอักษรแรกบนสีหมวด ชื่อ รอบบิล และราคา
class _ChargeRow extends StatelessWidget {
  const _ChargeRow({
    required this.subscription,
    required this.isToday,
    required this.onTap,
    super.key,
  });

  final Subscription subscription;
  final bool isToday;
  final VoidCallback onTap;

  /// ชื่อแคบกว่านี้ (ที่ตัวอักษรปกติ) ให้ราคาลงไปอยู่ใต้ชื่อ
  /// เกณฑ์เดียวกับการ์ดใน Sub
  static const _minNameWidth = 110.0;
  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final color = categoryColorOf(subscription.category);
    // ตัดตามตัวที่ตาเห็น ไม่ใช่ UTF-16 เหมือน SubscriptionCard
    final initial = subscription.name.characters.first.toUpperCase();
    final priceText = formatBaht(subscription.price);
    final priceStyle = text.titleSmall!;
    final price = Text(priceText, maxLines: 1, style: priceStyle);

    return _RowCard(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stacked =
                constraints.maxWidth -
                    _Tile.size -
                    _gap * 2 -
                    singleLineWidth(context, priceText, priceStyle) <
                scaledLength(context, _minNameWidth);

            return Row(
              children: [
                // ตัวอักษรแรกซ้ำกับชื่อ screen reader ไม่ต้องอ่าน
                ExcludeSemantics(
                  child: _Tile(
                    fill: color.hex,
                    child: Text(
                      initial,
                      style: text.labelLarge!.copyWith(
                        color: t.inkOnFill(color.hex),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: _gap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        subscription.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyLarge!.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        [
                          if (isToday) 'ตัดเงินวันนี้' else 'ตัดเงิน',
                          subscription.billingCycle.label,
                        ].join(' · '),
                        style: text.labelSmall!.copyWith(color: t.ink2),
                      ),
                      if (stacked) ...[const SizedBox(height: 4), price],
                    ],
                  ),
                ),
                if (!stacked) ...[const SizedBox(width: _gap), price],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// สี่เหลี่ยมมุมมนหน้ารายการ บอกชนิดด้วยรูป
class _Tile extends StatelessWidget {
  const _Tile({required this.fill, required this.child});

  final Color fill;
  final Widget child;

  static const size = 28.0;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withNoTextScaling(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(9),
        ),
        child: child,
      ),
    );
  }
}
