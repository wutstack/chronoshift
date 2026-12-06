/// กติกาของมุมมองปฏิทินรายเดือนใน Time: วันไหนมีอะไร และวันที่เลือกมีอะไรบ้าง
library;

import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/domain/task_grouping.dart';
import 'package:chronoshifts/features/sub/domain/billing_schedule.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/time/domain/conflict.dart';
import 'package:chronoshifts/features/time/domain/day_agenda.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';

/// เครื่องหมายของวันหนึ่งในปฏิทิน
///
/// - `dueTask` งานที่ยังไม่เสร็จครบกำหนดวันนั้น
/// - `event` มีนัดวันนั้น
/// - `charge` บริการที่กำลังใช้งานตัดเงินวันนั้น
/// - `conflict` มีนัดชนกันอย่างน้อยหนึ่งคู่
typedef DayMarks = ({bool dueTask, bool event, bool charge, bool conflict});

/// วันที่ไม่มีอะไรเลย
const DayMarks noMarks = (
  dueTask: false,
  event: false,
  charge: false,
  conflict: false,
);

/// เครื่องหมายของทุกวันในเดือน [month] ที่มีอย่างน้อยหนึ่งอย่าง
///
/// วันที่ไม่อยู่ใน map คือวันว่าง ([noMarks]) ของที่อยู่นอกเดือนไม่นับ ถึง
/// [events] จะส่งมาเกินเดือนก็ตาม
///
/// ไม่รับ "วันนี้" เพราะไม่มีกติกาข้อไหนขึ้นกับวันนี้: วันตัดเงินมาจากชุดรอบบิล
/// ของบริการ ([chargeDatesIn]) ไม่ใช่ "รอบถัดไป ณ วันนี้" เดือนที่ผ่านมาแล้วจึง
/// ยังเห็นวันที่ถูกตัดไป
Map<DateTime, DayMarks> monthMarks({
  required DateTime month,
  required List<Task> tasks,
  required List<Event> events,
  required List<Subscription> subscriptions,
}) {
  bool inMonth(DateTime day) =>
      day.year == month.year && day.month == month.month;

  final dueDays = <DateTime>{
    for (final task in tasks)
      if (!task.done)
        if (dueDateOf(task) case final due? when inMonth(due)) due,
  };
  final monthEvents = [
    for (final event in events)
      if (inMonth(dateOnly(event.date))) event,
  ];
  final eventDays = {for (final event in monthEvents) dateOnly(event.date)};
  final clashDays = conflictDays(monthEvents);
  final chargeDays = {
    for (final subscription in subscriptions)
      ...chargeDatesIn(subscription, month),
  };

  return {
    for (final day in {...dueDays, ...eventDays, ...chargeDays})
      day: (
        dueTask: dueDays.contains(day),
        event: eventDays.contains(day),
        charge: chargeDays.contains(day),
        conflict: clashDays.contains(day),
      ),
  };
}

/// วันตัดเงินของ [subscription] ที่ตกในเดือนของ [month] สำหรับปฏิทิน
///
/// - ยกเลิกแล้วไม่มีวันตัดเงิน
/// - รายวันไม่ทำเครื่องหมาย ตัดทุกวันจนเครื่องหมายไม่บอกอะไร
///   (Out of Scope ของ spec ชุด Pop Bento)
/// - ต่ออัตโนมัติ: ทุกรอบในเดือนจากชุดรอบบิลที่เริ่มที่วันที่บันทึก
///   ([billingOnOrAfter]) เดือนก่อนวันที่บันทึกไม่มี
/// - ปิดต่ออายุ: วันที่บันทึกวันเดียว ถึงจะเลยมาแล้วก็ยังอยู่ที่วันนั้น
///   ไม่เลื่อนตามรอบ เพราะบริการไม่ได้ต่อเอง
List<DateTime> chargeDatesIn(Subscription subscription, DateTime month) {
  if (subscription.status != SubscriptionStatus.active) return const [];
  if (subscription.billingCycle == BillingCycle.daily) return const [];

  final first = DateTime(month.year, month.month);
  final last = DateTime(month.year, month.month + 1, 0);
  final saved = dateOnly(subscription.nextBillingDate);

  if (!renewsAutomatically(
    autoRenew: subscription.autoRenew,
    status: subscription.status,
  )) {
    return saved.isBefore(first) || saved.isAfter(last) ? const [] : [saved];
  }

  final dates = <DateTime>[];
  var next = billingOnOrAfter(saved, subscription.billingCycle, first);
  while (!next.isAfter(last)) {
    dates.add(next);
    next = billingOnOrAfter(
      saved,
      subscription.billingCycle,
      DateTime(next.year, next.month, next.day + 1),
    );
  }
  return dates;
}

/// นัดหนึ่งนัดในรายการของวัน พร้อมนัดที่ชนกับมันทุกใบ (ว่าง = ไม่ชน)
typedef CalendarEvent = ({Event event, List<Event> conflicts});

/// ทุกอย่างของวันที่เลือกในปฏิทิน เรียงตามลำดับที่แสดง
typedef CalendarDayItems = ({
  List<CalendarEvent> events,
  List<Task> tasks,
  List<Subscription> charges,
});

/// รายการของวัน [date]: นัดเรียงตามเวลาเริ่มพร้อมคู่ที่ชน งานที่ยังไม่เสร็จที่
/// ครบกำหนดวันนั้น และบริการที่ตัดเงินวันนั้น
///
/// กติกาเดียวกับเครื่องหมายของ [monthMarks] วันที่มีเครื่องหมายจึงมีรายการ
/// ของเครื่องหมายนั้นเสมอ
CalendarDayItems calendarDayItems({
  required DateTime date,
  required List<Task> tasks,
  required List<Event> events,
  required List<Subscription> subscriptions,
}) {
  final day = dateOnly(date);
  final dayEvents = [
    for (final event in events)
      if (dateOnly(event.date) == day) event,
  ];
  final pairs = conflictPairs(dayEvents);
  // นัดที่เริ่มพร้อมกันคงลำดับที่ส่งมา แบบเดียวกับ conflictPairs — `sort`
  // ของ Dart ไม่รับประกันลำดับของตัวที่เท่ากัน
  final byStart = [...dayEvents.indexed]
    ..sort((a, b) {
      final start = a.$2.start.compareTo(b.$2.start);
      return start != 0 ? start : a.$1.compareTo(b.$1);
    });

  return (
    events: [
      for (final (_, event) in byStart)
        (event: event, conflicts: conflictsOf(event, pairs)),
    ],
    tasks: sortTasks(
      tasks.where((task) => !task.done && dueDateOf(task) == day),
    ),
    charges: [
      for (final subscription in subscriptions)
        if (chargeDatesIn(subscription, day).contains(day)) subscription,
    ],
  );
}
