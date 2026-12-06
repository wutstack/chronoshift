import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/date_status_chip.dart';
import 'package:chronoshifts/core/widgets/lens_entrance.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/page_enter.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/domain/task_grouping.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_card.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_group_card.dart';
import 'package:chronoshifts/features/time/domain/conflict.dart';
import 'package:chronoshifts/features/time/domain/day_agenda.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/presentation/widgets/conflict_banner.dart';
import 'package:chronoshifts/features/time/presentation/widgets/hour_grid.dart';
import 'package:chronoshifts/features/time/presentation/widgets/week_strip.dart';
import 'package:flutter/material.dart';

/// เนื้อหาที่หน้า Day แสดง โดยยังใช้หัวข้อและแถบสัปดาห์ชุดเดียวกัน
enum DayViewSection { all, tasks, events }

/// มุมมองรายวันของงานหรือนัดหมาย: หัวข้อวันที่ แถบสัปดาห์ แล้วเนื้อของวันนั้น
///
/// เข้ามุมมองแล้วหัวข้อ แถบสัปดาห์ และเนื้อของวันไล่ขึ้นทีละชิ้น
/// ([EntranceItem]) เปลี่ยนวันแล้วเนื้อเลื่อนเข้าทางข้างตามทิศของวันที่
/// (`PageEnter.slide`) หัวข้อกับแถบสัปดาห์ไม่จางใหม่ แถบเลื่อนเองตามสัปดาห์
class DayView extends StatelessWidget {
  const DayView({
    required this.projects,
    required this.tasks,
    required this.events,
    required this.date,
    required this.now,
    required this.onShiftDate,
    required this.onSelectDate,
    required this.onOpenTask,
    required this.onOpenEvent,
    required this.onJoinMeeting,
    this.weekEvents,
    this.section = DayViewSection.all,
    this.onAddEvent,
    this.onAddTask,
    super.key,
  });

  final List<Project> projects;
  final List<Task> tasks;

  /// นัดของวันที่เปิดอยู่ `null` = ยังไม่ได้ข้อมูลมา ต่างจากรายการว่างที่
  /// หมายถึงวันนั้นว่าง
  final List<Event>? events;

  /// นัดทั้งสัปดาห์ของวันที่เปิดอยู่ ใช้ติดป้าย "!" บนแถบสัปดาห์
  /// `null` = ใช้แค่ [events] ของวันที่เปิดอยู่
  final List<Event>? weekEvents;

  final DayViewSection section;

  /// วันที่ที่เปิดอยู่
  final DateTime date;

  /// ตอนนี้ — วันใช้ตัดสินว่าเปิดวันนี้อยู่ไหม เวลาใช้วาดเส้น "ตอนนี้"
  ///
  /// รับมาจากข้างนอกให้เชื่อนาฬิกาตัวเดียวกับหน้าอื่นและให้เทสต์ตรึงได้
  final DateTime now;

  /// เลื่อนวันที่ไป N วัน แถบสัปดาห์ส่ง ±7
  final ValueChanged<int> onShiftDate;
  final ValueChanged<DateTime> onSelectDate;
  final ValueChanged<Task> onOpenTask;
  final ValueChanged<Event> onOpenEvent;
  final ValueChanged<Uri> onJoinMeeting;

  /// ทางลัดจากกล่องว่าง `null` = ไม่แสดงปุ่ม
  final VoidCallback? onAddEvent;
  final VoidCallback? onAddTask;

  @override
  Widget build(BuildContext context) {
    final today = dateOnly(now);
    final isToday = date == today;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 132),
      children: [
        EntranceItem(
          index: 0,
          child: DayHeading(
            date: date,
            today: today,
            onSelectDate: onSelectDate,
          ),
        ),
        const SizedBox(height: 10),
        EntranceItem(
          index: 1,
          child: WeekStrip(
            date: date,
            today: today,
            conflictDays: conflictDays(weekEvents ?? events ?? const []),
            onSelectDate: onSelectDate,
            onShiftWeek: (weeks) => onShiftDate(weeks * DateTime.daysPerWeek),
          ),
        ),
        const SizedBox(height: 18),
        PageEnter(
          trigger: date,
          slide: true,
          child: _DayContent(
            projects: projects,
            tasks: tasks,
            events: events,
            section: section,
            date: date,
            today: today,
            // เส้นตอนนี้มีเฉพาะวันนี้ วันอื่นไม่มี "ตอนนี้" ให้ชี้
            now: isToday
                ? Duration(hours: now.hour, minutes: now.minute)
                : null,
            onOpenTask: onOpenTask,
            onOpenEvent: onOpenEvent,
            onJoinMeeting: onJoinMeeting,
            onAddEvent: onAddEvent,
            onAddTask: onAddTask,
          ),
        ),
      ],
    );
  }
}

class _DayContent extends StatelessWidget {
  const _DayContent({
    required this.projects,
    required this.tasks,
    required this.events,
    required this.section,
    required this.date,
    required this.today,
    required this.now,
    required this.onOpenTask,
    required this.onOpenEvent,
    required this.onJoinMeeting,
    required this.onAddEvent,
    required this.onAddTask,
  });

  final List<Project> projects;
  final List<Task> tasks;
  final List<Event>? events;
  final DayViewSection section;
  final DateTime date;
  final DateTime today;
  final Duration? now;
  final ValueChanged<Task> onOpenTask;
  final ValueChanged<Event> onOpenEvent;
  final ValueChanged<Uri> onJoinMeeting;
  final VoidCallback? onAddEvent;
  final VoidCallback? onAddTask;

  @override
  Widget build(BuildContext context) {
    final dayTasks = tasksOnDate(tasks: tasks, date: date);
    final dayEvents = events;
    final pairs = conflictPairs(dayEvents ?? const []);
    // ผู้ใช้เลื่อนไปดูวันอื่นได้ คำว่า "วันนี้" ใช้ได้เฉพาะตอนเป็นวันนี้จริง
    final dayWord = date == today ? 'วันนี้' : 'วันที่เลือก';
    // ต่อจากหัวข้อและแถบสัปดาห์ของ DayView
    var slot = 2;
    Widget rise(Widget child) => EntranceItem(index: slot++, child: child);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // มุมมองรวมไม่มีงานก็ไม่ต้องมีหัวข้องาน มุมมองงานต้องบอกว่าว่าง
        if (section == DayViewSection.tasks ||
            (section == DayViewSection.all && dayTasks.isNotEmpty)) ...[
          rise(_SectionTitle('กำลังทำใน$dayWord', count: dayTasks.length)),
          if (dayTasks.isEmpty)
            // มุมมองนี้มีแค่งาน ถ้าไม่บอกอะไรเลยจอจะโล่งเหมือนโหลดไม่ขึ้น
            rise(
              _EmptyDay(
                message: 'ไม่มีงานที่ต้องทำใน$dayWord',
                actionLabel: 'เพิ่มงาน',
                onAction: onAddTask,
              ),
            )
          else
            for (final group in groupTasks(
              projects: projects,
              tasks: [for (final entry in dayTasks) entry.task],
              filterId: null,
            ))
              rise(
                _DayTaskGroup(
                  group: group,
                  entries: dayTasks,
                  today: today,
                  onOpenTask: onOpenTask,
                ),
              ),
          if (section == DayViewSection.all) const SizedBox(height: 14),
        ],
        if (section != DayViewSection.tasks) ...[
          if (pairs.isNotEmpty) ...[
            rise(ConflictBanner(pairs: pairs)),
            const SizedBox(height: 16),
          ],
          rise(_SectionTitle('นัดหมาย', count: dayEvents?.length ?? 0)),
          if (dayEvents != null && dayEvents.isEmpty)
            rise(
              _EmptyDay(
                message: 'ไม่มีนัดหมายใน$dayWord',
                actionLabel: 'เพิ่มนัดหมาย',
                onAction: onAddEvent,
              ),
            )
          else if (dayEvents != null)
            rise(
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: HourGrid(
                  events: dayEvents,
                  pairs: pairs,
                  projects: projects,
                  now: now,
                  onOpenEvent: onOpenEvent,
                  onJoinMeeting: onJoinMeeting,
                ),
              ),
            ),
        ],
      ],
    );
  }
}

/// หัวหมวด เช่น "นัดหมาย" พร้อมป้ายนับ
///
/// เป็น heading โหนดเดียวที่อ่านทั้งชื่อหมวดและจำนวน เช่น "นัดหมาย 3 รายการ"
/// screen reader กระโดดหัวข้อแล้วได้ยินจำนวนไปด้วย
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;

    return Semantics(
      container: true,
      header: true,
      headingLevel: 2,
      label: count > 0 ? '$title $count รายการ' : title,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
        child: Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(title, style: text.headlineSmall),
            if (count > 0)
              // ไม่ใส่ alignment ให้ Container ไม่งั้นมันยืดเต็มความกว้าง
              // ที่ Wrap ให้ ป้ายกลายเป็นแถบยาวบรรทัดของตัวเอง (เจอใน smoke)
              Container(
                constraints: const BoxConstraints(minWidth: 24),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: timeAccent.hex,
                  borderRadius: BorderRadius.circular(radiusChip),
                ),
                child: CountUpText(
                  '$count',
                  textAlign: TextAlign.center,
                  style: text.labelMedium!.copyWith(color: t.inkOnAccent),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// งานของวันที่เปิดอยู่ที่สังกัดโปรเจกต์เดียวกัน ในการ์ดหน้าตาเดียวกับ Space
///
/// ใช้หัวการ์ดและแถวงานตัวเดียวกับ Space แต่ไม่มีช่องติ๊ก ไม่มีปุ่มแก้
/// โปรเจกต์ และแตะงานแล้วพาไปที่งานนั้นใน Space ตามพฤติกรรมเดิมของมุมมองนี้
/// ป้ายท้ายแถวบอกว่าวันนั้นเป็นวันครบกำหนดหรืออยู่กลางช่วง ไม่ใช่สถานะเทียบ
/// กับวันนี้ เพราะผู้ใช้กำลังดูวันอื่นได้
class _DayTaskGroup extends StatelessWidget {
  const _DayTaskGroup({
    required this.group,
    required this.entries,
    required this.today,
    required this.onOpenTask,
  });

  final TaskGroup group;
  final List<DayTask> entries;
  final DateTime today;
  final ValueChanged<Task> onOpenTask;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final project = group.project;
    final color = project == null ? inboxColor : paletteColorOf(project.color);
    final ids = {for (final task in group.tasks) task.id};

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radiusTile),
          boxShadow: t.shadowCard,
        ),
        child: Material(
          color: t.surface,
          borderRadius: BorderRadius.circular(radiusTile),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ProjectCardHeader(
                project: project,
                summary: summarizeTasks(group.tasks, today: today),
                editable: false,
              ),
              for (final entry in entries)
                if (ids.contains(entry.task.id))
                  DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: t.lineSoft)),
                    ),
                    child: TaskCard(
                      task: entry.task,
                      today: today,
                      accent: color,
                      onTap: () => onOpenTask(entry.task),
                      onToggleDone: null,
                      chip: entry.due
                          ? StatusChip(
                              label: entry.label,
                              background: t.statusFutureBg,
                              foreground: t.statusFutureFg,
                            )
                          : StatusChip(
                              label: entry.label,
                              background: t.statusActiveBg,
                              foreground: t.statusActiveFg,
                            ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

/// กล่องบอกว่าวันนั้นว่าง พร้อมทางลัดให้เพิ่มรายการ
///
/// ดีไซน์ใช้กรอบเส้นประ ซึ่งใน Flutter ต้องวาดเองด้วย CustomPainter — เส้นทึบ
/// จาง ๆ สื่อว่า "ช่องนี้ว่างอยู่" ได้เท่ากัน จึงยังไม่คุ้มที่จะเขียน
class _EmptyDay extends StatelessWidget {
  const _EmptyDay({
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
      constraints: const BoxConstraints(minHeight: 60),
      decoration: BoxDecoration(
        color: t.surface,
        border: Border.all(color: t.line),
        borderRadius: BorderRadius.circular(radiusCard),
      ),
      // ไม่พอวางแถวเดียวให้ปุ่มลงบรรทัดใหม่ ถ้าบีบข้อความจะหักกลางคำ
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Text(
              message,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium!.copyWith(color: t.ink2),
            ),
            if (onAction != null)
              _PillButton(label: actionLabel, onTap: onAction!),
          ],
        ),
      ),
    );
  }
}

/// ปุ่มรองทรงเม็ดยาสีของ Lens Time
class _PillButton extends StatelessWidget {
  const _PillButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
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
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
              decoration: BoxDecoration(
                color: t.surfaceOf(timeAccent),
                borderRadius: BorderRadius.circular(radiusChip),
              ),
              child: Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.labelSmall!.copyWith(color: t.inkOf(timeAccent)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
