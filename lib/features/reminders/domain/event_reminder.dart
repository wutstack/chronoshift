import 'package:chronoshifts/core/domain/day_time.dart';
import 'package:chronoshifts/features/reminders/domain/reminder.dart';
import 'package:chronoshifts/features/time/domain/conflict.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';

/// นาทีที่เตือนก่อนนัด
///
/// ticket 01 ใช้ค่าเดียวกับทุกนัด ticket 05 เปลี่ยนเป็นค่ารายนัด
/// (`Event.reminderMinutes`) และค่าตั้งต้นจากหน้าตั้งค่า
const defaultEventReminderMinutes = 15;

/// จัดคิวการเตือนล่วงหน้าไม่เกินนี้ (rolling window — ADR-0010)
const reminderWindow = Duration(days: 14);

/// จัดคิวไม่เกินเท่านี้รายการ เอาที่ใกล้สุดก่อน
///
/// Android ไม่ได้จำกัดที่ 64 แต่ Samsung จำกัด alarm ทั้งแอปไว้ 500 และ
/// iOS จำกัด 64 ใช้ตัวเลขเดียวกันไว้เผื่อวันที่รองรับ iOS
const reminderLimit = 64;

/// วันเวลาที่เตือนนัด [event] ก่อน [minutes] นาที
///
/// นับจากเวลาเริ่มของช่วงไม่ว่าง ([EventBusy.busy]) นัดออนไซต์จึงนับจากเวลา
/// ออกเดินทาง ผลอาจตกวันก่อนหน้า (นัด 00:10 เดินทาง 30 นาที เตือนก่อน 15
/// นาที = 23:25 ของวันก่อน) สร้างด้วยส่วนประกอบของวันเวลา ไม่ใช่ `subtract`
/// จึงได้เวลาตามนาฬิกาแม้คร่อมช่วงเปลี่ยนเวลาออมแสง
DateTime eventReminderAt(Event event, {required int minutes}) => DateTime(
  event.date.year,
  event.date.month,
  event.date.day,
  0,
  event.busy.from.inMinutes - minutes,
);

/// การเตือนของนัด [event] ก่อน [minutes] นาที พร้อมข้อความ
///
/// นัดออนไซต์ที่เผื่อเวลาเดินทางบอกเวลาออกเดินทางเป็นหลัก นอกนั้นบอกว่า
/// นัดเริ่มในอีกกี่นาที (`docs/notification-tickets/spec.md`)
Reminder eventReminder(Event event, {required int minutes}) {
  final lead = formatDayLength(Duration(minutes: minutes));
  final time = '${formatDayTime(event.start)}–${formatDayTime(event.end)}';
  final leavesEarly = event.kind == EventKind.onsite && event.travelMinutes > 0;

  return Reminder(
    key: 'event:${event.id}',
    kind: ReminderKind.event,
    fireAt: eventReminderAt(event, minutes: minutes),
    title: leavesEarly
        ? 'อีก $lead ออกเดินทาง'
        : '${event.title} เริ่มใน $lead',
    body: leavesEarly
        ? '${event.title} · $time\n'
              'เวลาเดินทาง '
              '${formatDayLength(Duration(minutes: event.travelMinutes))}'
        : '$time · ${event.kind.label}',
    target: AgendaTarget(event.date),
  );
}

/// การเตือนที่ต้องจัดคิว ณ [now]
///
/// เฉพาะที่เวลาเตือนอยู่หลัง [now] ไม่เกิน [window] เรียงตามเวลาเตือน
/// (เท่ากันเรียงตาม key) แล้วตัดเหลือ [limit] รายการที่ใกล้สุด เวลาที่ผ่าน
/// ไปแล้วไม่ถูกจัด — แอปไม่เตือนย้อนหลัง
List<Reminder> upcomingReminders({
  required List<Event> events,
  required DateTime now,
  Duration window = reminderWindow,
  int limit = reminderLimit,
}) {
  final end = now.add(window);
  final reminders =
      [
          for (final event in events)
            eventReminder(event, minutes: defaultEventReminderMinutes),
        ].where((r) => r.fireAt.isAfter(now) && !r.fireAt.isAfter(end)).toList()
        ..sort((a, b) {
          final byTime = a.fireAt.compareTo(b.fireAt);
          return byTime != 0 ? byTime : a.key.compareTo(b.key);
        });
  return reminders.length > limit ? reminders.sublist(0, limit) : reminders;
}
