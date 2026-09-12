import 'package:chronoshifts/core/domain/day_time.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/time/domain/conflict.dart';
import 'package:chronoshifts/features/time/domain/day_agenda.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/presentation/event_kind_style.dart';
import 'package:flutter/material.dart';

/// เนื้อหาที่หน้า Day แสดง โดยยังใช้ตัวเลือกวันที่และ layout เดิมร่วมกัน
enum DayViewSection { all, tasks, events }

/// มุมมองรายวันของงานหรือนัดหมาย โดยใช้ตัวเลือกวันที่ชุดเดียวกัน
class DayView extends StatelessWidget {
  const DayView({
    required this.projects,
    required this.tasks,
    required this.events,
    required this.date,
    required this.today,
    required this.onShiftDate,
    required this.onSelectDate,
    required this.onOpenTask,
    required this.onOpenEvent,
    required this.onJoinMeeting,
    this.section = DayViewSection.all,
    super.key,
  });

  final List<Project> projects;
  final List<Task> tasks;

  /// `null` = ยังไม่ได้นัดของวันนี้มา ต่างจากรายการว่างที่หมายถึงวันนั้นว่าง
  final List<Event>? events;

  final DayViewSection section;

  /// วันที่ที่เปิดอยู่
  final DateTime date;

  /// วันปัจจุบัน — รับมาจากข้างนอกให้ปุ่ม "กลับมาวันนี้" เชื่อนาฬิกาตัวเดียว
  /// กับที่หน้าอื่นใช้ และให้เทสต์ตรึงวันได้
  final DateTime today;

  final ValueChanged<int> onShiftDate;
  final ValueChanged<DateTime> onSelectDate;
  final ValueChanged<Task> onOpenTask;
  final ValueChanged<Event> onOpenEvent;
  final ValueChanged<Uri> onJoinMeeting;

  @override
  Widget build(BuildContext context) {
    final isToday = date == dateOnly(today);
    final dayTasks = tasksOnDate(tasks: tasks, date: date);
    final projectsById = {
      for (final project in projects) project.id: project,
    };
    final dayEvents = events;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 132),
      children: [
        _DateNavigator(
          date: date,
          isToday: isToday,
          onShiftDate: onShiftDate,
        ),
        if (!isToday)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: _BackToToday(onTap: () => onSelectDate(dateOnly(today))),
          ),
        if (section != DayViewSection.events && dayTasks.isNotEmpty) ...[
          const _Subhead('กำลังทำในวันนี้'),
          for (final entry in dayTasks)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _DayTaskCard(
                entry: entry,
                project: projectsById[entry.task.projectId],
                onTap: () => onOpenTask(entry.task),
              ),
            ),
          const SizedBox(height: 14),
        ],
        if (section != DayViewSection.tasks) ...[
          const _Subhead('นัดหมาย'),
          if (dayEvents != null && dayEvents.isEmpty) const _NoEvents(),
          for (final entry in withConflicts(dayEvents ?? const []))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _EventCard(
                event: entry.event,
                conflictWith: entry.conflictWith?.title,
                project: projectsById[entry.event.projectId],
                onTap: () => onOpenEvent(entry.event),
                onJoinMeeting: onJoinMeeting,
              ),
            ),
        ],
      ],
    );
  }
}

/// หัววันที่พร้อมปุ่มเลื่อนวันก่อนหน้า/ถัดไป
class _DateNavigator extends StatelessWidget {
  const _DateNavigator({
    required this.date,
    required this.isToday,
    required this.onShiftDate,
  });

  final DateTime date;
  final bool isToday;
  final ValueChanged<int> onShiftDate;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          _NavButton(
            icon: Icons.chevron_left_rounded,
            label: 'วันก่อนหน้า',
            onTap: () => onShiftDate(-1),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  // "วันนี้" สื่อกับผู้ใช้มากกว่า "วันจันทร์" ตอนที่มันคือ
                  // วันนี้จริง ๆ ส่วนวันที่เต็มอยู่บรรทัดล่างเสมอ จึงไม่หายไป
                  isToday ? 'วันนี้' : thaiWeekday(date),
                  style: text.titleMedium,
                ),
                const SizedBox(height: 1),
                Text(
                  thaiFullDate(date),
                  style: text.bodySmall!.copyWith(color: t.ink2),
                ),
              ],
            ),
          ),
          _NavButton(
            icon: Icons.chevron_right_rounded,
            label: 'วันถัดไป',
            onTap: () => onShiftDate(1),
          ),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: () {
          hapticSelect(context);
          onTap();
        },
        child: MinTapTarget(
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: t.surface,
              border: Border.all(color: t.line),
              borderRadius: BorderRadius.circular(radiusButton),
              boxShadow: t.shadowCard,
            ),
            child: Icon(icon, size: 22, color: t.ink2),
          ),
        ),
      ),
    );
  }
}

class _BackToToday extends StatelessWidget {
  const _BackToToday({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Center(
      child: Semantics(
        button: true,
        label: 'กลับมาวันนี้',
        child: GestureDetector(
          onTap: onTap,
          child: MinTapTarget(
            child: ExcludeSemantics(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: t.surfaceOf(timeAccent),
                  borderRadius: BorderRadius.circular(radiusChip),
                ),
                child: Text(
                  'กลับมาวันนี้',
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall!.copyWith(color: t.inkOf(timeAccent)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// หัวข้อกลุ่มเล็ก ๆ คั่นระหว่างงานกับนัดหมาย
class _Subhead extends StatelessWidget {
  const _Subhead(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 11),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.labelMedium!.copyWith(color: context.tokens.ink2),
      ),
    );
  }
}

/// กล่องบอกว่าวันนั้นไม่มีนัด
///
/// ดีไซน์ใช้กรอบเส้นประ ซึ่งใน Flutter ต้องวาดเองด้วย CustomPainter — เส้นทึบ
/// จาง ๆ สื่อว่า "ช่องนี้ว่างอยู่" ได้เท่ากัน จึงยังไม่คุ้มที่จะเขียน
class _NoEvents extends StatelessWidget {
  const _NoEvents();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: t.surface,
        border: Border.all(color: t.line),
        borderRadius: BorderRadius.circular(radiusCard),
      ),
      child: Text(
        'ไม่มีนัดหมายในวันนี้',
        style: Theme.of(
          context,
        ).textTheme.bodyMedium!.copyWith(color: t.ink3),
      ),
    );
  }
}

/// การ์ดที่มีแถบสีของโปรเจกต์อยู่ขอบซ้าย ใช้ทั้งกับงานและกับนัด
class _AccentCard extends StatelessWidget {
  const _AccentCard({
    required this.accent,
    required this.padding,
    required this.onTap,
    required this.child,
    this.outline,
  });

  final PaletteColor accent;
  final EdgeInsets padding;
  final VoidCallback onTap;
  final Widget child;

  /// สีขอบแทนเส้นปกติ ใช้ตอนการ์ดต้องเตือนอะไรบางอย่าง
  final Color? outline;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: t.surface,
            border: Border.all(color: outline ?? t.line),
            borderRadius: BorderRadius.circular(radiusCard),
            boxShadow: t.shadowCard,
          ),
          // แถบสีต้องอยู่ในกรอบที่ถูกตัดมุมแล้ว ไม่ใช่เป็นด้านหนึ่งของ Border
          // ของการ์ด — Flutter assert ทันทีถ้า Border สีแต่ละด้านไม่เท่ากัน
          // แล้วยังมี borderRadius ("A borderRadius can only be given on
          // borders with uniform colors")
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radiusCard),
            child: Container(
              padding: padding,
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(color: accent.hex, width: 3),
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// การ์ดของงานที่คร่อมวันนี้ — แตะแล้วกระโดดไปดูงานนั้นใน Space
class _DayTaskCard extends StatelessWidget {
  const _DayTaskCard({
    required this.entry,
    required this.project,
    required this.onTap,
  });

  final DayTask entry;
  final Project? project;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final color = paletteColorOf(project?.color);

    // "ครบกำหนด" ใช้สีสถานะอนาคตตามต้นแบบ (เหลือง = ใกล้ถึงกำหนด) ส่วนวันที่
    // อยู่กลางช่วงใช้สีของโปรเจกต์เอง เพราะมันไม่ใช่สถานะเตือนอะไร
    final labelBg = entry.due ? t.statusFutureBg : t.surfaceOf(color);
    final labelFg = entry.due ? t.statusFutureFg : t.inkOf(color);

    return _AccentCard(
      accent: color,
      padding: const EdgeInsets.fromLTRB(11, 11, 13, 11),
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.task.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  project?.name ?? inboxColor.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelSmall!.copyWith(color: t.ink2),
                ),
              ],
            ),
          ),
          const SizedBox(width: 11),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: labelBg,
              borderRadius: BorderRadius.circular(radiusStatusChip),
            ),
            child: Text(
              entry.label,
              style: text.labelSmall!.copyWith(color: labelFg),
            ),
          ),
        ],
      ),
    );
  }
}

/// การ์ดของนัดหนึ่งนัด — แตะเพื่อแก้ไข
class _EventCard extends StatelessWidget {
  const _EventCard({
    required this.event,
    required this.conflictWith,
    required this.project,
    required this.onTap,
    required this.onJoinMeeting,
  });

  final Event event;

  /// ชื่อนัดที่เวลาชนกัน `null` = ไม่ชนกับใคร
  final String? conflictWith;
  final Project? project;
  final VoidCallback onTap;
  final ValueChanged<Uri> onJoinMeeting;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final color = paletteColorOf(project?.color);
    final meetingUri = event.meetingUri;

    final card = _AccentCard(
      accent: color,
      padding: const EdgeInsets.fromLTRB(13, 13, 14, 13),
      outline: conflictWith == null ? null : t.statusOverdueBorder,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  event.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyLarge,
                ),
              ),
              const SizedBox(width: 7),
              // ไอคอนไม่ได้แทนคำ — ประเภทถูกอ่านออกเสียงจาก label ข้างล่าง
              Icon(event.kind.icon, size: 14, color: t.ink3),
            ],
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              ProjectDot(color: color, size: 6),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  // ประเภทอยู่เป็นคำด้วย ไม่ใช่มีแค่ไอคอน — ผู้ใช้ที่ใช้
                  // screen reader หรืออ่านไอคอนไม่ออกต้องรู้เหมือนกัน
                  '${project?.name ?? inboxColor.name} · ${event.kind.label}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelSmall!.copyWith(color: t.ink2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _TimeChip(
                start: event.start,
                end: event.end,
                conflicting: conflictWith != null,
              ),
              if (meetingUri != null)
                _JoinButton(onTap: () => onJoinMeeting(meetingUri)),
            ],
          ),
          // บอกด้วยไอคอนและข้อความว่าชนกับนัดไหน ไม่ใช่สื่อด้วยสีอย่างเดียว
          // — คนตาบอดสีและ screen reader ต้องได้ข้อมูลเดียวกัน
          if (conflictWith != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 13,
                  color: t.statusOverdueFg,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    'ชนกับ "$conflictWith"',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelSmall!.copyWith(
                      color: t.statusOverdueFg,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );

    // ศูนย์นาที = ไม่ต้องเผื่อเวลาเดินทาง แถบที่บอก "0 นาที 09:00–09:00"
    // ไม่ได้ให้ข้อมูลอะไรเลย
    if (event.kind != EventKind.onsite || event.travelMinutes == 0) {
      return card;
    }

    return Column(
      children: [
        _TravelBar(event: event),
        card,
      ],
    );
  }
}

/// แถบเวลาเดินทางเหนือการ์ดของนัดออนไซต์
///
/// แยกเป็นแถบของตัวเองไม่ใช่บรรทัดในการ์ด เพราะมันคือเวลาที่ถูกจองไว้ *ก่อน*
/// เวลานัด ผู้ใช้ต้องกวาดตาแล้วเห็นว่าต้องออกจากบ้านกี่โมง
class _TravelBar extends StatelessWidget {
  const _TravelBar({required this.event});

  final Event event;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    // เวลาที่ต้องออกเดินทางคือขอบซ้ายของช่วงไม่ว่าง ไม่ใช่เลขที่คำนวณเองที่นี่
    // — ถ้าลบเองซ้ำ วันที่กติกาเปลี่ยน แถบบนจอกับการตรวจนัดชนจะเพี้ยนออกจากกัน
    final leaveAt = event.busy.from;

    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: t.inset,
        borderRadius: BorderRadius.circular(radiusInput),
      ),
      child: Row(
        children: [
          Icon(Icons.directions_walk_rounded, size: 15, color: t.ink2),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'เวลาเดินทาง ${event.travelMinutes} นาที',
              style: text.labelSmall!.copyWith(color: t.ink2),
            ),
          ),
          Text(
            '${formatDayTime(leaveAt)}–${formatDayTime(event.start)}',
            style: text.labelSmall!.copyWith(color: t.ink2),
          ),
        ],
      ),
    );
  }
}

class _TimeChip extends StatelessWidget {
  const _TimeChip({
    required this.start,
    required this.end,
    required this.conflicting,
  });

  final Duration start;
  final Duration end;

  /// นัดนี้ชนกับนัดอื่น — ชิปเปลี่ยนเป็นสีเตือนและไอคอนนาฬิกาเป็นไอคอนเตือน
  final bool conflicting;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final range = '${formatDayTime(start)}–${formatDayTime(end)}';
    final foreground = conflicting ? t.inkOnAccent : t.ink2;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: conflicting ? t.statusOverdueFg : t.sunk,
        borderRadius: BorderRadius.circular(radiusStatusChip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            conflicting ? Icons.warning_amber_rounded : Icons.schedule_rounded,
            size: 12,
            color: foreground,
          ),
          const SizedBox(width: 5),
          Text(
            range,
            style: Theme.of(
              context,
            ).textTheme.labelSmall!.copyWith(color: foreground),
          ),
        ],
      ),
    );
  }
}

class _JoinButton extends StatelessWidget {
  const _JoinButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      button: true,
      label: 'เข้าประชุม',
      child: GestureDetector(
        // แตะปุ่มนี้ต้องไม่เปิดฟอร์มแก้ไขข้างหลังไปด้วย — GestureDetector
        // ตัวในชนะการชิงท่าทางอยู่แล้ว แต่ต้องเป็น opaque ไม่ใช่ปล่อยผ่าน
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: MinTapTarget(
          child: ExcludeSemantics(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: timeAccent.hex,
                borderRadius: BorderRadius.circular(radiusStatusChip),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.videocam_rounded,
                    size: 13,
                    color: t.inkOnAccent,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'เข้าประชุม',
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall!.copyWith(color: t.inkOnAccent),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
