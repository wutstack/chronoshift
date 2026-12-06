import 'package:chronoshifts/core/domain/day_time.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/subscription_summary.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/today/domain/today_digest.dart';
import 'package:flutter_test/flutter_test.dart';

final _stamp = DateTime.utc(2026, 12);

/// วันที่ในเดือนธันวาคม 2569 — วันนี้ของทุกเทสต์คือวันที่ 4
DateTime day(int d) => DateTime(2026, 12, d);

/// เวลาบนนาฬิกาของวันที่ 4
DateTime at(int hour, [int minute = 0]) => DateTime(2026, 12, 4, hour, minute);

Duration hm(int hour, [int minute = 0]) =>
    Duration(hours: hour, minutes: minute);

Task task(
  String title, {
  DateTime? start,
  DateTime? end,
  bool done = false,
  String? projectId,
}) => Task(
  id: title,
  title: title,
  done: done,
  projectId: projectId,
  startDate: start,
  endDate: end,
  createdAt: _stamp,
  updatedAt: _stamp,
);

Event event(
  String title, {
  required Duration start,
  required Duration end,
  DateTime? date,
  EventKind kind = EventKind.online,
  int travelMinutes = 0,
}) => Event(
  id: title,
  title: title,
  date: date ?? day(4),
  start: start,
  end: end,
  kind: kind,
  travelMinutes: travelMinutes,
  createdAt: _stamp,
  updatedAt: _stamp,
);

Subscription sub(
  String name, {
  required DateTime next,
  double price = 100,
  BillingCycle cycle = BillingCycle.monthly,
  bool autoRenew = true,
  SubscriptionStatus status = SubscriptionStatus.active,
}) => Subscription(
  id: name,
  name: name,
  category: SubCategory.other,
  billingCycle: cycle,
  price: price,
  nextBillingDate: next,
  autoRenew: autoRenew,
  status: status,
  createdAt: _stamp,
  updatedAt: _stamp,
);

TodayDigest digest({
  List<Task> tasks = const [],
  List<Event> events = const [],
  List<Subscription> subscriptions = const [],
  DateTime? now,
}) => buildTodayDigest(
  tasks: tasks,
  events: events,
  subscriptions: subscriptions,
  now: now ?? at(8, 12),
);

void main() {
  group('งานวันนี้', () {
    test('งานที่ช่วงวันที่คร่อมวันนี้ขึ้นเป็นช่วงทำงาน', () {
      final rows = todayTasks([
        task('คร่อม', start: day(2), end: day(10)),
      ], today: day(4));

      expect(rows.single.status, TodayTaskStatus.inProgress);
      expect(rows.single.label, 'ช่วงทำงาน');
    });

    test('วันจบตรงกับวันนี้ = ครบกำหนด', () {
      final rows = todayTasks([
        task('ส่ง', start: day(1), end: day(4)),
      ], today: day(4));

      expect(rows.single.status, TodayTaskStatus.due);
      expect(rows.single.label, 'ครบกำหนด');
    });

    test('งานที่เลยกำหนดขึ้นพร้อมจำนวนวันที่เลย', () {
      final rows = todayTasks([
        task('ค้าง', start: day(1), end: day(2)),
      ], today: day(4));

      expect(rows.single.status, TodayTaskStatus.overdue);
      expect(rows.single.overdueDays, 2);
      expect(rows.single.label, 'เลยกำหนด 2 วัน');
    });

    test('งานที่เสร็จแล้วไม่ขึ้น ทั้งที่เลยกำหนดและที่คร่อมวันนี้', () {
      final rows = todayTasks([
        task('เสร็จแล้วเลยกำหนด', end: day(1), done: true),
        task('เสร็จแล้ววันนี้', start: day(4), end: day(4), done: true),
      ], today: day(4));

      expect(rows, isEmpty);
    });

    test('งานที่ไม่มีวันที่และงานในอนาคตไม่ขึ้น', () {
      final rows = todayTasks([
        task('ไม่มีวันที่'),
        task('อนาคต', start: day(5), end: day(9)),
      ], today: day(4));

      expect(rows, isEmpty);
    });

    test('งานที่มีวันที่ข้างเดียวใช้ข้างที่มีแทนอีกข้าง', () {
      final rows = todayTasks([
        task('มีแต่วันจบเมื่อวาน', end: day(3)),
        task('มีแต่วันเริ่มวันนี้', start: day(4)),
      ], today: day(4));

      expect(rows.map((r) => (r.task.title, r.status)), [
        ('มีแต่วันจบเมื่อวาน', TodayTaskStatus.overdue),
        ('มีแต่วันเริ่มวันนี้', TodayTaskStatus.due),
      ]);
    });

    test('งานในกล่องเข้าที่มีวันที่ขึ้นด้วย', () {
      final rows = todayTasks([
        task('กล่องเข้า', end: day(4)),
        task('ในโปรเจกต์', end: day(4), projectId: 'p1'),
      ], today: day(4));

      expect(rows.map((r) => r.task.title), ['กล่องเข้า', 'ในโปรเจกต์']);
    });

    test('เรียง เลยกำหนด (เลยนานสุดก่อน) → ครบกำหนด → ช่วงทำงาน', () {
      final rows = todayTasks([
        task('ช่วงทำงาน', start: day(3), end: day(8)),
        task('ครบกำหนด', start: day(1), end: day(4)),
        task('เลย 1 วัน', end: day(3)),
        task('เลย 3 วัน', end: day(1)),
      ], today: day(4));

      expect(rows.map((r) => r.task.title), [
        'เลย 3 วัน',
        'เลย 1 วัน',
        'ครบกำหนด',
        'ช่วงทำงาน',
      ]);
    });

    test('งานเลยกำหนดจำนวนวันเท่ากัน เรียงตามวันเริ่มแบบ Space', () {
      final rows = todayTasks([
        task('เริ่มทีหลัง', start: day(2), end: day(3)),
        task('เริ่มก่อน', start: day(1), end: day(3)),
      ], today: day(4));

      expect(rows.map((r) => r.task.title), ['เริ่มก่อน', 'เริ่มทีหลัง']);
    });

    test('เวลาที่ติดมากับวันที่ไม่ทำให้งานเปลี่ยนกลุ่ม', () {
      final rows = todayTasks([
        task('จบวันนี้ตอนเช้า', end: DateTime(2026, 12, 4, 7)),
      ], today: DateTime(2026, 12, 4, 23, 30));

      expect(rows.single.status, TodayTaskStatus.due);
    });

    test('ตัดที่ห้าแถว แต่ยังนับงานเลยกำหนดครบทุกงาน', () {
      final result = digest(
        tasks: [
          for (var i = 1; i <= 6; i++) task('ค้าง $i', end: day(3)),
          task('วันนี้', end: day(4)),
        ],
      );

      expect(result.tasks.items, hasLength(todayListLimit));
      expect(result.tasks.total, 7);
      expect(result.tasks.more, 2);
      expect(result.overdueTaskCount, 6);
    });
  });

  group('นัดหมาย', () {
    test('มีเฉพาะนัดของวันนี้ เรียงตามเวลาเริ่ม', () {
      final rows = todayEvents([
        event('บ่าย', start: hm(14), end: hm(15)),
        event('พรุ่งนี้', start: hm(9), end: hm(10), date: day(5)),
        event('เช้า', start: hm(9), end: hm(10)),
      ], now: at(8));

      expect(rows.map((r) => r.event.title), ['เช้า', 'บ่าย']);
    });

    test(
      'เริ่มพร้อมกัน นัดที่จบก่อนขึ้นก่อน เวลาเท่ากันทุกอย่างเรียงตาม id',
      () {
        final rows = todayEvents([
          event('ข ยาว', start: hm(9), end: hm(11)),
          event('ค สั้น', start: hm(9), end: hm(10)),
          event('ก สั้น', start: hm(9), end: hm(10)),
        ], now: at(8));

        expect(rows.map((r) => r.event.title), ['ก สั้น', 'ค สั้น', 'ข ยาว']);
      },
    );

    test('นัดที่จบแล้วยังอยู่ในรายการแต่ถูกทำเครื่องหมาย', () {
      final rows = todayEvents([
        event('จบแล้ว', start: hm(8), end: hm(9)),
        event('จบนาทีนี้', start: hm(9), end: hm(10)),
        event('ยังไม่จบ', start: hm(9, 30), end: hm(11)),
      ], now: at(10));

      expect(rows.map((r) => (r.event.title, r.past)), [
        ('จบแล้ว', true),
        ('จบนาทีนี้', true),
        ('ยังไม่จบ', false),
      ]);
    });

    test('ไม่จำกัดจำนวนนัด', () {
      final result = digest(
        events: [
          for (var h = 9; h < 17; h++)
            event('นัด $h', start: hm(h), end: hm(h, 30)),
        ],
      );

      expect(result.events, hasLength(8));
    });

    test('นัดถัดไปคือนัดแรกที่ยังไม่จบ พร้อมเวลาจนถึงเวลาเริ่ม', () {
      final result = digest(
        events: [
          event('เมื่อเช้า', start: hm(7), end: hm(8)),
          event('ลูกค้า', start: hm(10, 30), end: hm(12)),
          event('บ่าย', start: hm(14), end: hm(15)),
        ],
        now: at(8, 12),
      );

      final next = result.nextEvent!;
      expect(next.item.event.title, 'ลูกค้า');
      expect(next.startsIn, hm(2, 18));
      expect(next.ongoing, isFalse);
    });

    test('นัดที่กำลังเกิดอยู่ยังเป็นนัดถัดไป', () {
      final next = digest(
        events: [event('ประชุม', start: hm(9), end: hm(10))],
        now: at(9, 20),
      ).nextEvent!;

      expect(next.item.event.title, 'ประชุม');
      expect(next.startsIn, -hm(0, 20));
      expect(next.ongoing, isTrue);
    });

    test('ทุกนัดจบแล้ว ไม่มีนัดถัดไป', () {
      final result = digest(
        events: [event('จบแล้ว', start: hm(9), end: hm(10))],
        now: at(18),
      );

      expect(result.nextEvent, isNull);
      expect(result.events, hasLength(1));
    });

    test('เวลาออกเดินทางมีเฉพาะนัดออนไซต์ที่มีเวลาเดินทาง', () {
      final rows = todayEvents([
        event(
          'ออนไซต์',
          start: hm(10, 30),
          end: hm(12),
          kind: EventKind.onsite,
          travelMinutes: 45,
        ),
        event(
          'ออนไซต์ไม่เดินทาง',
          start: hm(13),
          end: hm(14),
          kind: EventKind.onsite,
        ),
        event('ออนไลน์', start: hm(15), end: hm(16), travelMinutes: 30),
      ], now: at(8));

      expect(rows.map((r) => r.leaveAt), [hm(9, 45), null, null]);
    });

    test('เวลาออกเดินทางก่อนเที่ยงคืนแสดงเป็นเวลาของเมื่อคืน', () {
      final row = todayEvents([
        event(
          'ดึก',
          start: hm(0, 15),
          end: hm(1),
          kind: EventKind.onsite,
          travelMinutes: 30,
        ),
      ], now: at(0)).single;

      expect(formatDayTime(row.leaveAt!), '23:45');
    });

    test('นัดที่ช่วงไม่ว่างทับกันติดป้ายชน รวมเวลาเดินทาง', () {
      final rows = todayEvents([
        event('ออนไลน์', start: hm(9), end: hm(10)),
        event(
          'ออนไซต์',
          start: hm(10, 15),
          end: hm(11),
          kind: EventKind.onsite,
          travelMinutes: 30,
        ),
        event('เย็น', start: hm(17), end: hm(18)),
      ], now: at(8));

      expect(rows.map((r) => r.conflictWith?.title), [
        'ออนไซต์',
        'ออนไลน์',
        null,
      ]);
    });
  });

  group('ใกล้ตัดเงิน', () {
    test('ภายในเจ็ดวันขึ้น วันที่แปดไม่ขึ้น', () {
      final rows = upcomingCharges([
        sub('วันนี้', next: day(4)),
        sub('วันที่เจ็ด', next: day(11)),
        sub('วันที่แปด', next: day(12)),
      ], today: day(4));

      expect(rows.map((r) => (r.subscription.name, r.days)), [
        ('วันนี้', 0),
        ('วันที่เจ็ด', 7),
      ]);
    });

    test('ที่เลยกำหนดขึ้นด้วยและอยู่บนสุด ที่ยกเลิกแล้วไม่ขึ้น', () {
      final rows = upcomingCharges([
        sub('พรุ่งนี้', next: day(5)),
        sub('เลยกำหนด', next: day(1), autoRenew: false),
        sub('ยกเลิกแล้ว', next: day(4), status: SubscriptionStatus.cancelled),
      ], today: day(4));

      expect(rows.map((r) => (r.subscription.name, r.days)), [
        ('เลยกำหนด', -3),
        ('พรุ่งนี้', 1),
      ]);
    });

    test('ต่ออัตโนมัติไม่เลยกำหนด นับวันถึงรอบที่เลื่อนแล้ว', () {
      final rows = upcomingCharges([
        // 30 พ.ย. เลื่อนเป็น 30 ธ.ค. เกินหน้าต่าง
        sub('รายเดือน', next: DateTime(2026, 11, 30)),
        // เริ่มตัดตั้งแต่ 1 ธ.ค. รอบถัดไปคือวันนี้
        sub('รายวัน', next: day(1), cycle: BillingCycle.daily),
      ], today: day(4));

      expect(rows.map((r) => (r.subscription.name, r.days)), [('รายวัน', 0)]);
    });

    test('วันเท่ากันเรียงตามชื่อ', () {
      final rows = upcomingCharges([
        sub('Spotify', next: day(5)),
        sub('Netflix', next: day(5)),
      ], today: day(4));

      expect(rows.map((r) => r.subscription.name), ['Netflix', 'Spotify']);
    });

    test('ตัดที่ห้าแถวพร้อมจำนวนที่เหลือ', () {
      final result = digest(
        subscriptions: [
          for (var i = 0; i < 7; i++) sub('บริการ $i', next: day(4 + i)),
        ],
      );

      expect(result.charges.items, hasLength(todayListLimit));
      expect(result.charges.more, 2);
    });

    test(
      'ยอดในหน้าต่างนับรายเดือนครั้งเดียว รายวันทุกวัน ไม่นับที่เลยกำหนด',
      () {
        final result = digest(
          subscriptions: [
            sub('รายเดือน', next: day(4), price: 419),
            sub(
              'รายปี',
              next: day(10),
              price: 1200,
              cycle: BillingCycle.yearly,
            ),
            // ตัดวันที่ 9 ถึง 11 = สามวัน
            sub('รายวัน', next: day(9), price: 40, cycle: BillingCycle.daily),
            sub('เลยกำหนด', next: day(2), price: 999, autoRenew: false),
            sub('เกินหน้าต่าง', next: day(20), price: 999),
            // 3 พ.ย. เลื่อนเป็น 3 ธ.ค. ซึ่งผ่านไปแล้ว รอบถัดไปคือ 3 ม.ค.
            sub('ตัดไปแล้วเดือนนี้', next: DateTime(2026, 11, 3), price: 999),
            sub(
              'ยกเลิกแล้ว',
              next: day(5),
              price: 999,
              status: SubscriptionStatus.cancelled,
            ),
          ],
        );

        expect(result.upcomingChargeTotal, 419 + 1200 + 40 * 3);
        expect(result.upcomingChargeCount, 3);
      },
    );

    test('บริการราคาศูนย์ไม่ถูกนับเป็นบริการที่จะตัดเงิน', () {
      final result = digest(
        subscriptions: [sub('ฟรี', next: day(5), price: 0)],
      );

      expect(result.charges.total, 1);
      expect(result.upcomingChargeCount, 0);
    });

    test('ยอดเดือนนี้ตรงกับการ์ดสรุปของ Sub', () {
      final subscriptions = [
        sub('ต้นเดือนหน้า', next: DateTime(2027, 1, 2), price: 300),
        sub('ปลายเดือนนี้', next: day(28), price: 149),
        sub('รายวัน', next: day(30), price: 10, cycle: BillingCycle.daily),
      ];

      expect(
        digest(subscriptions: subscriptions).chargedThisMonth,
        buildSubscriptionSummary(
          subscriptions,
          today: day(4),
        )!.chargedThisMonth,
      );
    });

    test('ไม่มีบริการ ยอดเป็นศูนย์', () {
      final result = digest();

      expect(result.charges.isEmpty, isTrue);
      expect(result.upcomingChargeTotal, 0);
      expect(result.chargedThisMonth, 0);
    });
  });

  group('คำทักทาย', () {
    test('เปลี่ยนตามช่วงเวลา', () {
      expect(todayGreeting(at(0)), 'อรุณสวัสดิ์');
      expect(todayGreeting(at(11, 59)), 'อรุณสวัสดิ์');
      expect(todayGreeting(at(12)), 'สวัสดีตอนบ่าย');
      expect(todayGreeting(at(17, 59)), 'สวัสดีตอนบ่าย');
      expect(todayGreeting(at(18)), 'สวัสดีตอนเย็น');
    });
  });

  group('ทั้งหน้า', () {
    test('วันนี้คือวันของ now ที่ตัดเวลาออก', () {
      expect(digest(now: at(23, 59)).today, day(4));
    });

    test('ว่างเมื่อไม่มีอะไรเลย', () {
      expect(digest().isEmpty, isTrue);
      expect(digest(tasks: [task('ไม่มีวันที่')]).isEmpty, isTrue);
    });

    test('มีอย่างใดอย่างหนึ่งก็ไม่ว่าง', () {
      expect(digest(tasks: [task('วันนี้', end: day(4))]).isEmpty, isFalse);
      expect(
        digest(
          events: [event('นัด', start: hm(9), end: hm(10))],
        ).isEmpty,
        isFalse,
      );
      expect(
        digest(subscriptions: [sub('ซับ', next: day(6))]).isEmpty,
        isFalse,
      );
    });
  });

  group('เคลียร์งานวันนี้ครบเพราะการติ๊ก', () {
    TodayList<TodayTask> list(List<String> titles) => TodayList(
      todayTasks([for (final t in titles) task(t, end: day(4))], today: day(4)),
    );

    test('งานสุดท้ายถูกติ๊กจากหน้านี้', () {
      expect(
        clearedByTicking(
          before: list(['สไลด์']),
          after: list([]),
          ticked: {'สไลด์'},
        ),
        isTrue,
      );
    });

    test('สองงานสุดท้ายหายพร้อมกัน มีงานที่ติ๊กจากหน้านี้', () {
      expect(
        clearedByTicking(
          before: list(['สไลด์', 'อีเมล']),
          after: list([]),
          ticked: {'อีเมล'},
        ),
        isTrue,
      );
    });

    test('งานสุดท้ายหายด้วยเหตุอื่น ไม่ฉลอง', () {
      // เลื่อนวัน ลบ หรือติ๊กจาก Lens อื่น — ไม่มีใน ticked
      expect(
        clearedByTicking(before: list(['สไลด์']), after: list([]), ticked: {}),
        isFalse,
      );
    });

    test('ติ๊กงานก่อนหน้าไปแล้ว แต่งานสุดท้ายหายด้วยเหตุอื่น ไม่ฉลอง', () {
      expect(
        clearedByTicking(
          before: list(['อีเมล']),
          after: list([]),
          ticked: {'สไลด์'},
        ),
        isFalse,
      );
    });

    test('ยังเหลืองาน ไม่ฉลอง', () {
      expect(
        clearedByTicking(
          before: list(['สไลด์', 'อีเมล']),
          after: list(['อีเมล']),
          ticked: {'สไลด์'},
        ),
        isFalse,
      );
    });

    test('ว่างอยู่แล้ว ไม่ฉลองซ้ำ', () {
      expect(
        clearedByTicking(before: list([]), after: list([]), ticked: {'สไลด์'}),
        isFalse,
      );
    });
  });
}
