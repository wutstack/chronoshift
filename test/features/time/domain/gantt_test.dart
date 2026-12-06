import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/time/domain/gantt.dart';
import 'package:flutter_test/flutter_test.dart';

final _today = DateTime(2026, 8, 24);

Project _project({
  String id = 'p1',
  String name = 'รีแบรนด์เว็บไซต์',
  DateTime? startDate,
  DateTime? endDate,
}) {
  final now = DateTime.utc(2026, 8, 24);
  return Project(
    id: id,
    name: name,
    color: 'purple',
    startDate: startDate,
    endDate: endDate,
    createdAt: now,
    updatedAt: now,
  );
}

Task _task({
  String id = 't1',
  String? projectId,
  DateTime? startDate,
  DateTime? endDate,
  bool done = false,
}) {
  final now = DateTime.utc(2026, 8, 24);
  return Task(
    id: id,
    title: 'ออกแบบหน้าแรก',
    done: done,
    projectId: projectId,
    startDate: startDate,
    endDate: endDate,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('ganttWindow', () {
    test('ไม่มีข้อมูลเลย ยังได้ช่วงขั้นต่ำ -3..+14 เผื่อขอบข้างละวัน', () {
      final window = ganttWindow(
        projects: const [],
        tasks: const [],
        today: _today,
      );

      expect(window.start, DateTime(2026, 8, 20), reason: 'วันนี้ -3 -1');
      expect(window.dayCount, 20, reason: '-4 ถึง +15 คือ 20 วัน');
    });

    test('วันที่ที่อยู่ในช่วงขั้นต่ำอยู่แล้ว ไม่ขยายช่วง', () {
      final window = ganttWindow(
        projects: [_project(startDate: _today, endDate: _today)],
        tasks: const [],
        today: _today,
      );

      expect(window.start, DateTime(2026, 8, 20));
      expect(window.dayCount, 20);
    });

    test('โปรเจกต์ที่เริ่มก่อนช่วงขั้นต่ำ ดันขอบซ้ายออกไป', () {
      final window = ganttWindow(
        projects: [_project(startDate: DateTime(2026, 8, 3))],
        tasks: const [],
        today: _today,
      );

      expect(
        window.start,
        DateTime(2026, 8, 2),
        reason: 'เผื่อขอบอีกหนึ่งวัน',
      );
    });

    test('งานที่จบหลังช่วงขั้นต่ำ ดันขอบขวาออกไป', () {
      final window = ganttWindow(
        projects: const [],
        tasks: [_task(endDate: DateTime(2026, 9, 29))],
        today: _today,
      );

      final last = window.start.add(Duration(days: window.dayCount - 1));
      expect(last, DateTime(2026, 9, 30));
    });

    test('มีวันที่ข้างเดียวก็ยังนับ', () {
      final window = ganttWindow(
        projects: const [],
        tasks: [_task(startDate: DateTime(2026, 7, 3))],
        today: _today,
      );

      expect(window.start, DateTime(2026, 7, 2));
    });

    test('เวลาในวันที่ไม่ทำให้ช่วงเพี้ยน', () {
      final window = ganttWindow(
        projects: const [],
        tasks: const [],
        today: DateTime(2026, 8, 24, 23, 59),
      );

      expect(window.start, DateTime(2026, 8, 20));
    });
  });

  group('ganttSpan', () {
    final windowStart = DateTime(2026, 8, 20);

    test('ไม่มีวันที่ทั้งคู่ ไม่มีแถบ', () {
      expect(ganttSpan(null, null, windowStart), isNull);
    });

    test('งานวันเดียวกินหนึ่งวัน', () {
      final span = ganttSpan(
        DateTime(2026, 8, 24),
        DateTime(2026, 8, 24),
        windowStart,
      );

      expect(span, (offset: 4, days: 1));
    });

    test('ช่วงหลายวันนับรวมวันจบด้วย', () {
      final span = ganttSpan(
        DateTime(2026, 8, 22),
        DateTime(2026, 8, 25),
        windowStart,
      );

      expect(span, (offset: 2, days: 4));
    });

    test('มีวันที่ข้างเดียว ใช้ค่าอีกฝั่งแทน', () {
      expect(
        ganttSpan(DateTime(2026, 8, 23), null, windowStart),
        (offset: 3, days: 1),
      );
      expect(
        ganttSpan(null, DateTime(2026, 8, 23), windowStart),
        (offset: 3, days: 1),
      );
    });

    test('แถบที่เริ่มก่อนขอบซ้าย ถูกตัดให้เริ่มที่ศูนย์และสั้นลง', () {
      final span = ganttSpan(
        DateTime(2026, 8, 17),
        DateTime(2026, 8, 21),
        windowStart,
      );

      expect(span, (offset: 0, days: 2), reason: 'เห็นแค่ 20–21');
    });
  });

  group('ganttGroups', () {
    test('โปรเจกต์ขึ้นทุกใบถึงจะไม่มีงาน เพราะตัวมันเองมีแถบ', () {
      final groups = ganttGroups(
        projects: [
          _project(),
          _project(id: 'p2', name: 'สุขภาพ'),
        ],
        tasks: const [],
      );

      expect(groups.map((g) => g.project?.id), ['p1', 'p2']);
    });

    test('งานที่ไม่มีวันที่ทั้งคู่ ไม่ขึ้นบนไทม์ไลน์', () {
      final groups = ganttGroups(
        projects: [_project()],
        tasks: [
          _task(projectId: 'p1'),
          _task(id: 't2', projectId: 'p1', startDate: _today),
        ],
      );

      expect(groups.single.tasks.map((t) => t.id), ['t2']);
    });

    test('กล่องเข้าอยู่ท้ายสุด และขึ้นเฉพาะเมื่อมีงานที่มีวันที่', () {
      final withInbox = ganttGroups(
        projects: [_project()],
        tasks: [_task(id: 't2', startDate: _today)],
      );
      expect(withInbox.map((g) => g.project?.id), ['p1', null]);

      final withoutInbox = ganttGroups(
        projects: [_project()],
        tasks: [_task()],
      );
      expect(withoutInbox.map((g) => g.project?.id), ['p1']);
    });

    test('งานที่เสร็จแล้วยังขึ้นบนไทม์ไลน์', () {
      final groups = ganttGroups(
        projects: [_project()],
        tasks: [_task(projectId: 'p1', startDate: _today, done: true)],
      );

      expect(groups.single.tasks.single.done, isTrue);
    });
  });

  group('ganttOffscreen', () {
    // ช่องมองเห็นวันที่ 10 ถึง 15 ของหน้าต่าง
    GanttSide? side(int offset, int days) => ganttOffscreen(
      (offset: offset, days: days),
      from: 10,
      to: 15,
    );

    test('แถบที่จบก่อนขอบซ้าย อยู่ฝั่งก่อน', () {
      expect(side(2, 3), GanttSide.before);
    });

    test('แถบที่เริ่มหลังขอบขวา อยู่ฝั่งหลัง', () {
      expect(side(20, 2), GanttSide.after);
    });

    test('แถบที่จบพอดีขอบซ้ายหรือเริ่มพอดีขอบขวา ไม่เหลือให้เห็น', () {
      expect(side(8, 2), GanttSide.before);
      expect(side(15, 1), GanttSide.after);
    });

    test('เห็นแค่ส่วนเดียวก็นับว่าอยู่ในจอ', () {
      expect(side(8, 3), isNull, reason: 'ล้นขอบซ้ายมาหนึ่งวัน');
      expect(side(14, 5), isNull, reason: 'ล้นขอบขวาออกไป');
      expect(side(12, 1), isNull);
    });

    test('แถบที่ยาวคร่อมทั้งช่องมอง อยู่ในจอ', () {
      expect(side(0, 40), isNull);
    });

    test('ช่องมองค้างกลางวันได้', () {
      expect(
        ganttOffscreen((offset: 9, days: 1), from: 9.9, to: 14.9),
        isNull,
        reason: 'ยังเห็นปลายวันที่ 9 อยู่หนึ่งในสิบวัน',
      );
      expect(
        ganttOffscreen((offset: 14, days: 1), from: 9.1, to: 14.1),
        isNull,
      );
      expect(
        ganttOffscreen((offset: 15, days: 1), from: 9.1, to: 14.9),
        GanttSide.after,
      );
    });
  });

  group('ganttRevealStart', () {
    test('แถบสั้นกว่าช่องมองอยู่กลางจอ ไม่ว่าจะอยู่ฝั่งไหน', () {
      // แถบวันที่ 30–31 ในช่องมองกว้าง 6 วัน: กลางแถบคือ 31 ขอบซ้ายคือ 28
      for (final side in GanttSide.values) {
        expect(
          ganttRevealStart(
            (offset: 30, days: 2),
            visibleDays: 6,
            side: side,
          ),
          28,
        );
      }
    });

    test('แถบยาวกว่าช่องมองทางขวา โผล่ต้นแถบพร้อมระยะเผื่อ', () {
      expect(
        ganttRevealStart(
          (offset: 30, days: 10),
          visibleDays: 6,
          side: GanttSide.after,
        ),
        29.5,
      );
    });

    test('แถบยาวกว่าช่องมองทางซ้าย โผล่ท้ายแถบพร้อมระยะเผื่อ', () {
      // ท้ายแถบคือวันที่ 12 (ไม่รวม) ขอบขวาของจอต้องอยู่ที่ 12.5
      expect(
        ganttRevealStart(
          (offset: 2, days: 10),
          visibleDays: 6,
          side: GanttSide.before,
        ),
        6.5,
      );
    });

    test('แถบที่ยาวพอดีช่องมองรวมระยะเผื่อ ยังวางกลางได้', () {
      expect(
        ganttRevealStart(
          (offset: 10, days: 5),
          visibleDays: 6,
          side: GanttSide.after,
        ),
        9.5,
      );
    });
  });
}
