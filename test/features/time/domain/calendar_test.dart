import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/time/domain/calendar.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:flutter_test/flutter_test.dart';

final _utc = DateTime.utc(2026, 12);

/// ธันวาคม 2569 — เดือนที่เทสต์ส่วนใหญ่เปิดดู
final december = DateTime(2026, 12);

DateTime dec(int day) => DateTime(2026, 12, day);

Duration at(int hour, [int minute = 0]) =>
    Duration(hours: hour, minutes: minute);

Task task(String title, {DateTime? start, DateTime? end, bool done = false}) =>
    Task(
      id: title,
      title: title,
      done: done,
      startDate: start,
      endDate: end,
      createdAt: _utc,
      updatedAt: _utc,
    );

Event event(
  String title, {
  required DateTime date,
  Duration? start,
  Duration? end,
}) => Event(
  id: title,
  title: title,
  date: date,
  start: start ?? at(9),
  // ไม่ส่งเวลาจบ = นัดยาวหนึ่งชั่วโมง
  end: end ?? (start ?? at(9)) + const Duration(hours: 1),
  kind: EventKind.online,
  createdAt: _utc,
  updatedAt: _utc,
);

Subscription service(
  String name, {
  required DateTime billing,
  BillingCycle cycle = BillingCycle.monthly,
  bool autoRenew = true,
  SubscriptionStatus status = SubscriptionStatus.active,
}) => Subscription(
  id: name,
  name: name,
  category: SubCategory.entertain,
  billingCycle: cycle,
  price: 100,
  nextBillingDate: billing,
  autoRenew: autoRenew,
  status: status,
  createdAt: _utc,
  updatedAt: _utc,
);

Map<DateTime, DayMarks> marksOf({
  DateTime? month,
  List<Task> tasks = const [],
  List<Event> events = const [],
  List<Subscription> subscriptions = const [],
}) => monthMarks(
  month: month ?? december,
  tasks: tasks,
  events: events,
  subscriptions: subscriptions,
);

void main() {
  group('monthMarks: งานครบกำหนด', () {
    test('งานที่ยังไม่เสร็จทำเครื่องหมายที่วันจบ ไม่ใช่ทุกวันในช่วง', () {
      final marks = marksOf(
        tasks: [task('ส่งสไลด์', start: dec(2), end: dec(4))],
      );

      expect(marks.keys, [dec(4)]);
      expect(marks[dec(4)], (
        dueTask: true,
        event: false,
        charge: false,
        conflict: false,
      ));
    });

    test('งานที่เสร็จแล้วไม่นับ', () {
      final marks = marksOf(
        tasks: [task('เสร็จแล้ว', end: dec(4), done: true)],
      );

      expect(marks, isEmpty);
    });

    test('งานที่มีแค่วันเริ่มครบกำหนดวันนั้น แบบเดียวกับมุมมองวันนี้', () {
      final marks = marksOf(tasks: [task('วันเดียว', start: dec(9))]);

      expect(marks[dec(9)]?.dueTask, isTrue);
    });

    test('งานที่คร่อมเข้ามาแต่ครบกำหนดเดือนหน้าไม่มีเครื่องหมายเดือนนี้', () {
      final marks = marksOf(
        tasks: [
          task('ยาว', start: dec(20), end: DateTime(2027, 1, 5)),
          task('ไม่มีวันที่'),
        ],
      );

      expect(marks, isEmpty);
    });
  });

  group('monthMarks: นัดหมายและนัดชน', () {
    test('วันที่มีนัดมีเครื่องหมายนัด นัดนอกเดือนไม่นับ', () {
      final marks = marksOf(
        events: [
          event('ประชุม', date: dec(10)),
          event('เดือนหน้า', date: DateTime(2027)),
          event('เดือนก่อน', date: DateTime(2026, 11, 30)),
        ],
      );

      expect(marks.keys, [dec(10)]);
      expect(marks[dec(10)]?.event, isTrue);
      expect(marks[dec(10)]?.conflict, isFalse);
    });

    test('นัดที่ทับกันทำเครื่องหมายนัดชน นัดที่ต่อกันพอดีไม่ชน', () {
      final marks = marksOf(
        events: [
          event('A', date: dec(4), start: at(10, 30), end: at(12)),
          event('B', date: dec(4), start: at(11, 30), end: at(13)),
          event('C', date: dec(5), start: at(9), end: at(10)),
          event('D', date: dec(5), start: at(10), end: at(11)),
        ],
      );

      expect(marks[dec(4)]?.conflict, isTrue);
      expect(marks[dec(5)]?.event, isTrue);
      expect(marks[dec(5)]?.conflict, isFalse);
    });

    test('นัดเวลาซ้อนกันแต่คนละวันไม่ชน', () {
      final marks = marksOf(
        events: [
          event('A', date: dec(4)),
          event('B', date: dec(5)),
        ],
      );

      expect(marks.values.any((day) => day.conflict), isFalse);
    });
  });

  group('chargeDatesIn', () {
    test('รายเดือนต่ออัตโนมัติมีรอบในทุกเดือนหลังวันที่บันทึก', () {
      final netflix = service('Netflix', billing: DateTime(2026, 9, 15));

      expect(chargeDatesIn(netflix, december), [dec(15)]);
      expect(chargeDatesIn(netflix, DateTime(2027, 3)), [
        DateTime(2027, 3, 15),
      ]);
      // เดือนที่ผ่านมาแล้วยังเห็นรอบที่ถูกตัดไป
      expect(chargeDatesIn(netflix, DateTime(2026, 10)), [
        DateTime(2026, 10, 15),
      ]);
    });

    test('เดือนก่อนวันที่บันทึกไม่มีรอบ', () {
      final later = service('ใหม่', billing: DateTime(2027, 1, 15));

      expect(chargeDatesIn(later, december), isEmpty);
    });

    test('วันที่ 31 ตัดวันสุดท้ายของเดือนที่สั้นกว่า และกลับมาที่ 31', () {
      final end = service('สิ้นเดือน', billing: DateTime(2026, 1, 31));

      expect(chargeDatesIn(end, DateTime(2027, 2)), [DateTime(2027, 2, 28)]);
      expect(chargeDatesIn(end, DateTime(2027, 3)), [DateTime(2027, 3, 31)]);
      expect(chargeDatesIn(end, DateTime(2026, 11)), [DateTime(2026, 11, 30)]);
    });

    test('รายปีมีรอบเฉพาะเดือนครบรอบ', () {
      final yearly = service(
        'รายปี',
        billing: DateTime(2025, 12, 20),
        cycle: BillingCycle.yearly,
      );

      expect(chargeDatesIn(yearly, december), [dec(20)]);
      expect(chargeDatesIn(yearly, DateTime(2027)), isEmpty);
    });

    test('ปิดต่ออายุที่เลยกำหนดอยู่ที่วันที่บันทึก ไม่เลื่อนตามรอบ', () {
      final stopped = service(
        'ปิดต่อ',
        billing: DateTime(2026, 11, 3),
        autoRenew: false,
      );

      expect(chargeDatesIn(stopped, DateTime(2026, 11)), [
        DateTime(2026, 11, 3),
      ]);
      expect(chargeDatesIn(stopped, december), isEmpty);
    });

    test('รายวันไม่ทำเครื่องหมาย', () {
      final daily = service(
        'รายวัน',
        billing: dec(1),
        cycle: BillingCycle.daily,
      );

      expect(chargeDatesIn(daily, december), isEmpty);
    });

    test('ยกเลิกแล้วไม่มีวันตัดเงิน แม้วันที่บันทึกอยู่ในเดือน', () {
      final cancelled = service(
        'ยกเลิก',
        billing: dec(8),
        status: SubscriptionStatus.cancelled,
      );

      expect(chargeDatesIn(cancelled, december), isEmpty);
    });
  });

  test('monthMarks: วันเดียวมีครบทุกเครื่องหมาย', () {
    final marks = marksOf(
      tasks: [task('สไลด์', end: dec(4))],
      events: [
        event('A', date: dec(4), start: at(10, 30), end: at(12)),
        event('B', date: dec(4), start: at(11, 30), end: at(13)),
      ],
      subscriptions: [service('Netflix', billing: DateTime(2026, 6, 4))],
    );

    expect(marks, {
      dec(4): (dueTask: true, event: true, charge: true, conflict: true),
    });
  });

  group('calendarDayItems', () {
    test('นัดเรียงตามเวลาเริ่มพร้อมนัดที่ชนกับมันทุกใบ', () {
      final lunch = event(
        'กินข้าว',
        date: dec(4),
        start: at(11, 30),
        end: at(13),
      );
      final client = event(
        'พบลูกค้า',
        date: dec(4),
        start: at(10, 30),
        end: at(12),
      );
      final sprint = event(
        'สรุปสปรินต์',
        date: dec(4),
        start: at(14),
        end: at(15),
      );
      final other = event('วันอื่น', date: dec(5));

      final items = calendarDayItems(
        date: dec(4),
        tasks: const [],
        events: [lunch, sprint, other, client],
        subscriptions: const [],
      );

      expect(items.events.map((e) => e.event.title), [
        'พบลูกค้า',
        'กินข้าว',
        'สรุปสปรินต์',
      ]);
      expect(items.events[0].conflicts, [lunch]);
      expect(items.events[1].conflicts, [client]);
      expect(items.events[2].conflicts, isEmpty);
    });

    test('นัดที่เริ่มพร้อมกันคงลำดับที่ส่งมา', () {
      final items = calendarDayItems(
        date: dec(4),
        tasks: const [],
        events: [
          event('สร้างก่อน', date: dec(4)),
          event('สร้างทีหลัง', date: dec(4)),
        ],
        subscriptions: const [],
      );

      expect(items.events.map((e) => e.event.title), [
        'สร้างก่อน',
        'สร้างทีหลัง',
      ]);
    });

    test('งานที่ครบกำหนดวันนั้นและยังไม่เสร็จเท่านั้น', () {
      final items = calendarDayItems(
        date: dec(4),
        tasks: [
          task('ครบวันนี้', start: dec(1), end: dec(4)),
          task('กลางช่วง', start: dec(1), end: dec(8)),
          task('เสร็จแล้ว', end: dec(4), done: true),
          task('แค่วันเริ่ม', start: dec(4)),
        ],
        events: const [],
        subscriptions: const [],
      );

      expect(
        items.tasks.map((t) => t.title),
        unorderedEquals(['ครบวันนี้', 'แค่วันเริ่ม']),
      );
    });

    test('บริการที่ตัดเงินวันนั้นตามกติกาเดียวกับเครื่องหมาย', () {
      final items = calendarDayItems(
        date: dec(15),
        tasks: const [],
        events: const [],
        subscriptions: [
          service('Netflix', billing: DateTime(2026, 9, 15)),
          service('Spotify', billing: dec(16)),
          service('รายวัน', billing: dec(1), cycle: BillingCycle.daily),
        ],
      );

      expect(items.charges.map((s) => s.name), ['Netflix']);
    });
  });
}
