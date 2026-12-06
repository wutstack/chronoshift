import 'package:chronoshifts/features/reminders/domain/event_reminder.dart';
import 'package:chronoshifts/features/reminders/domain/reminder.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/domain/event_reminder_rules.dart';
import 'package:flutter_test/flutter_test.dart';

final _utc = DateTime.utc(2026, 11, 30);

Duration at(int hour, [int minute = 0]) =>
    Duration(hours: hour, minutes: minute);

Event event({
  String id = 'e1',
  String title = 'พบลูกค้าที่สยามพารากอน',
  DateTime? date,
  Duration? start,
  Duration? end,
  EventKind kind = EventKind.online,
  int travelMinutes = 30,
}) => Event(
  id: id,
  title: title,
  date: date ?? DateTime(2026, 12, 10),
  start: start ?? at(10, 30),
  end: end ?? at(12),
  kind: kind,
  travelMinutes: travelMinutes,
  createdAt: _utc,
  updatedAt: _utc,
);

void main() {
  group('eventReminderAt', () {
    test('นัดออนไลน์เตือนก่อนเวลาเริ่ม', () {
      expect(
        eventReminderAt(event(), minutes: 15),
        DateTime(2026, 12, 10, 10, 15),
      );
    });

    test('นัดออนไซต์ที่เผื่อเวลาเดินทางนับจากเวลาออกเดินทาง', () {
      expect(
        eventReminderAt(
          event(kind: EventKind.onsite, travelMinutes: 45),
          minutes: 15,
        ),
        DateTime(2026, 12, 10, 9, 30),
      );
    });

    test('นัดออนไซต์ที่ไม่เผื่อเวลาเดินทางนับจากเวลาเริ่ม', () {
      expect(
        eventReminderAt(
          event(kind: EventKind.onsite, travelMinutes: 0),
          minutes: 15,
        ),
        DateTime(2026, 12, 10, 10, 15),
      );
    });

    test('นัดออนไลน์ไม่สนเวลาเดินทางที่ค้างอยู่ในข้อมูล', () {
      expect(
        eventReminderAt(event(travelMinutes: 60), minutes: 15),
        DateTime(2026, 12, 10, 10, 15),
      );
    });

    test('นัดเช้ามืดเตือนย้อนไปวันก่อนหน้า', () {
      expect(
        eventReminderAt(
          event(start: at(0, 10), end: at(1), kind: EventKind.onsite),
          minutes: 15,
        ),
        DateTime(2026, 12, 9, 23, 25),
      );
    });

    test('ย้อนข้ามเดือนและปีได้', () {
      expect(
        eventReminderAt(
          event(date: DateTime(2027), start: at(0, 5), end: at(1)),
          minutes: 15,
        ),
        DateTime(2026, 12, 31, 23, 50),
      );
    });
  });

  group('eventReminder — ข้อความ', () {
    test('นัดออนไลน์บอกชื่อนัดว่าเริ่มในกี่นาที', () {
      final reminder = eventReminder(
        event(title: 'ประชุมสรุปสปรินต์', start: at(14), end: at(15)),
        minutes: 10,
      );

      expect(reminder.title, 'ประชุมสรุปสปรินต์ เริ่มใน 10 นาที');
      expect(reminder.body, '14:00–15:00 · ออนไลน์');
    });

    test('นัดออนไซต์ที่เผื่อเวลาเดินทางบอกเวลาออกเดินทางเป็นหลัก', () {
      final reminder = eventReminder(
        event(kind: EventKind.onsite, travelMinutes: 45),
        minutes: 15,
      );

      expect(reminder.title, 'อีก 15 นาที ออกเดินทาง');
      expect(
        reminder.body,
        'พบลูกค้าที่สยามพารากอน · 10:30–12:00\nเวลาเดินทาง 45 นาที',
      );
    });

    test('นัดออนไซต์ที่ไม่เผื่อเวลาเดินทางเขียนแบบนัดเริ่ม', () {
      final reminder = eventReminder(
        event(title: 'ตัดผม', kind: EventKind.onsite, travelMinutes: 0),
        minutes: 15,
      );

      expect(reminder.title, 'ตัดผม เริ่มใน 15 นาที');
      expect(reminder.body, '10:30–12:00 · ออนไซต์');
    });

    test('ระยะเป็นชั่วโมงใช้รูปแบบเดียวกับระยะเวลาในฟอร์มนัด', () {
      final reminder = eventReminder(
        event(kind: EventKind.onsite, travelMinutes: 90),
        minutes: 60,
      );

      expect(reminder.title, 'อีก 1 ชม. ออกเดินทาง');
      expect(reminder.body, endsWith('เวลาเดินทาง 1 ชม. 30 นาที'));
    });

    test('key ผูกกับ id ของนัด และแตะแล้วไปนัดหมายของวันนั้น', () {
      final reminder = eventReminder(event(id: 'abc'), minutes: 15);

      expect(reminder.key, 'event:abc');
      expect(reminder.kind, ReminderKind.event);
      expect(reminder.target, AgendaTarget(DateTime(2026, 12, 10)));
    });

    test('นัดเช้ามืดที่เตือนวันก่อน แตะแล้วยังไปวันของนัด', () {
      final reminder = eventReminder(
        event(start: at(0, 5), end: at(1)),
        minutes: 15,
      );

      expect(reminder.target, AgendaTarget(DateTime(2026, 12, 10)));
    });
  });

  group('upcomingReminders', () {
    final now = DateTime(2026, 12, 10, 9);

    test('เตือนก่อน 15 นาทีเป็นค่าคงที่ของ ticket 01', () {
      expect(defaultEventReminderMinutes, 15);
      final reminders = upcomingReminders(events: [event()], now: now);

      expect(reminders.single.fireAt, DateTime(2026, 12, 10, 10, 15));
    });

    test('ไม่เตือนย้อนหลัง: เวลาเตือนที่ผ่านไปแล้วหรือตรงกับตอนนี้หลุด', () {
      final reminders = upcomingReminders(
        events: [
          event(id: 'past', start: at(9, 5), end: at(10)),
          event(id: 'now', start: at(9, 15), end: at(10)),
          event(id: 'next', start: at(9, 16), end: at(10)),
        ],
        now: now,
      );

      expect(reminders.map((r) => r.key), ['event:next']);
    });

    test('ตัดที่ 14 วันข้างหน้าพอดี', () {
      final edge = DateTime(2026, 12, 24, 9);
      final reminders = upcomingReminders(
        events: [
          event(id: 'edge', date: DateTime(2026, 12, 24), start: at(9, 15)),
          event(id: 'beyond', date: DateTime(2026, 12, 24), start: at(9, 16)),
        ],
        now: now,
      );

      expect(reminderWindow, const Duration(days: 14));
      expect(reminders.map((r) => r.key), ['event:edge']);
      expect(reminders.single.fireAt, edge);
    });

    test('เรียงตามเวลาเตือน เท่ากันเรียงตาม key', () {
      final reminders = upcomingReminders(
        events: [
          event(id: 'c', date: DateTime(2026, 12, 11)),
          event(id: 'b'),
          event(id: 'a'),
          event(id: 'early', start: at(10), end: at(11)),
        ],
        now: now,
      );

      expect(reminders.map((r) => r.key), [
        'event:early',
        'event:a',
        'event:b',
        'event:c',
      ]);
    });

    test('เก็บเฉพาะที่ใกล้สุดไม่เกินเพดาน', () {
      final events = [
        for (var day = 0; day < 10; day++)
          for (var hour = 10; hour < 18; hour++)
            event(
              id: 'd$day-h$hour',
              date: DateTime(2026, 12, 10 + day),
              start: at(hour),
              end: at(hour, 30),
            ),
      ];

      final reminders = upcomingReminders(events: events, now: now);

      expect(reminderLimit, 64);
      expect(reminders, hasLength(64));
      expect(reminders.first.key, 'event:d0-h10');
      expect(reminders.last.key, 'event:d7-h17');
    });

    test('ไม่มีนัดก็ไม่มีการเตือน', () {
      expect(upcomingReminders(events: const [], now: now), isEmpty);
    });
  });
}
