import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/domain/task_grouping.dart';
import 'package:flutter_test/flutter_test.dart';

Project _project({String id = 'p1', String name = 'รีแบรนด์เว็บไซต์'}) {
  final now = DateTime.utc(2026, 8, 23);
  return Project(
    id: id,
    name: name,
    color: 'purple',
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
  final now = DateTime.utc(2026, 8, 23);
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
  group('summarizeTasks', () {
    final today = DateTime(2026, 8, 24);

    test('ชุดว่างเป็นศูนย์ทั้งหมด ไม่หารด้วยศูนย์', () {
      final summary = summarizeTasks(const [], today: today);

      expect(summary.total, 0);
      expect(summary.remaining, 0);
      expect(summary.progress, 0);
    });

    test('นับตามสถานะ และงานไม่มีวันที่นับแค่ในยอดรวม', () {
      final summary = summarizeTasks([
        _task(
          id: 'a',
          startDate: DateTime(2026, 8, 20),
          endDate: DateTime(2026, 8, 23),
        ),
        _task(id: 'b', startDate: today, endDate: today),
        _task(id: 'c', startDate: DateTime(2026, 8, 25)),
        _task(id: 'd'),
      ], today: today);

      expect(summary.total, 4);
      expect(summary.overdue, 1);
      expect(summary.active, 1);
      expect(summary.upcoming, 1);
      expect(summary.remaining, 4);
    });

    test('งานที่เสร็จแล้วแต่เลยกำหนด ไม่ถูกนับเป็นของค้าง', () {
      final summary = summarizeTasks([
        _task(endDate: DateTime(2026, 8), done: true),
      ], today: today);

      expect(summary.overdue, 0);
      expect(summary.done, 1);
      expect(summary.remaining, 0);
      expect(summary.progress, 1);
    });

    test('ใช้วันนี้ที่ส่งเข้ามา ไม่อ่านนาฬิกาเอง', () {
      final tasks = [_task(endDate: DateTime(2026, 8, 24))];

      expect(summarizeTasks(tasks, today: today).overdue, 0);
      expect(
        summarizeTasks(tasks, today: DateTime(2026, 8, 25)).overdue,
        1,
      );
    });

    test('ความคืบหน้าเป็นสัดส่วนงานที่เสร็จ', () {
      final summary = summarizeTasks([
        _task(id: 'a', done: true),
        _task(id: 'b'),
        _task(id: 'c'),
        _task(id: 'd'),
      ], today: today);

      expect(summary.progress, 0.25);
      expect(summary.remaining, 3);
    });
  });

  test('กล่องเข้าปักบนสุด และมาก่อนโปรเจกต์เสมอ', () {
    final groups = groupTasks(
      projects: [_project()],
      tasks: [
        _task(projectId: 'p1'),
        _task(id: 't2'),
      ],
      filterId: null,
    );

    expect(groups.map((g) => g.project?.id), [null, 'p1']);
  });

  test('ไม่มีงานในกล่องเข้า กลุ่มกล่องเข้าไม่โผล่', () {
    final groups = groupTasks(
      projects: [_project()],
      tasks: [_task(projectId: 'p1')],
      filterId: null,
    );

    expect(groups.single.project?.id, 'p1');
  });

  test('โปรเจกต์ที่ไม่มีงานถูกซ่อนในมุมมองทั้งหมด', () {
    final groups = groupTasks(
      projects: [
        _project(),
        _project(id: 'p2', name: 'สุขภาพ'),
      ],
      tasks: [_task(projectId: 'p2')],
      filterId: null,
    );

    expect(groups.map((g) => g.project?.id), ['p2']);
  });

  test('กรองโปรเจกต์ที่ไม่มีงาน ยังต้องเห็นกลุ่มเปล่าของมัน', () {
    final groups = groupTasks(
      projects: [_project()],
      tasks: const [],
      filterId: 'p1',
    );

    expect(groups.single.project?.id, 'p1');
    expect(groups.single.tasks, isEmpty);
  });

  test('กรองอยู่ กล่องเข้าไม่โผล่แม้จะมีงานค้าง', () {
    final groups = groupTasks(
      projects: [_project()],
      tasks: [
        _task(),
        _task(id: 't2', projectId: 'p1'),
      ],
      filterId: 'p1',
    );

    expect(groups.map((g) => g.project?.id), ['p1']);
  });

  test('กรองกล่องเข้า เห็นเฉพาะกล่องเข้า แม้โปรเจกต์อื่นจะมีงาน', () {
    final groups = groupTasks(
      projects: [_project()],
      tasks: [
        _task(),
        _task(id: 't2', projectId: 'p1'),
      ],
      filterId: inboxFilterId,
    );

    expect(groups.single.project, isNull);
    expect(groups.single.tasks.map((t) => t.id), ['t1']);
  });

  test('กรองกล่องเข้าที่ว่าง ยังต้องเห็นกลุ่มเปล่าของมัน', () {
    final groups = groupTasks(
      projects: [_project()],
      tasks: [_task(projectId: 'p1')],
      filterId: inboxFilterId,
    );

    expect(groups.single.project, isNull);
    expect(groups.single.tasks, isEmpty);
  });

  group('TaskGroupX', () {
    test('key ของกล่องเข้าคงที่ ส่วนโปรเจกต์ใช้ id ของตัวเอง', () {
      final groups = groupTasks(
        projects: [_project()],
        tasks: [
          _task(),
          _task(id: 't2', projectId: 'p1'),
        ],
        filterId: null,
      );

      expect(groups.map((g) => g.key), ['inbox', 'p1']);
    });

    test('แยกงานที่เสร็จออกจากงานที่ยังต้องทำ', () {
      final group = groupTasks(
        projects: const [],
        tasks: [
          _task(),
          _task(id: 't2').copyWith(done: true),
          _task(id: 't3'),
        ],
        filterId: null,
      ).single;

      expect(group.undone.map((t) => t.id), ['t1', 't3']);
      expect(group.done.map((t) => t.id), ['t2']);
    });

    test('เรียงงานที่ยังไม่เสร็จและมีวันที่ก่อนงานที่เสร็จหรือไม่มีวันที่', () {
      final tasks = [
        _task(id: 'ไม่มีวันที่'),
        _task(
          id: 'เสร็จแล้ว',
          done: true,
          startDate: DateTime(2026, 6),
          endDate: DateTime(2026, 6),
        ),
        _task(
          id: 'วันเริ่มทีหลัง',
          startDate: DateTime(2026, 6, 14),
          endDate: DateTime(2026, 6, 14),
        ),
        _task(
          id: 'วันเริ่มก่อน',
          startDate: DateTime(2026, 6, 9),
          endDate: DateTime(2026, 6, 9),
        ),
      ];

      expect(sortTasks(tasks).map((t) => t.id), [
        'วันเริ่มก่อน',
        'วันเริ่มทีหลัง',
        'ไม่มีวันที่',
        'เสร็จแล้ว',
      ]);
    });

    test('วันที่ข้างเดียวใช้เป็นวันเริ่มสำหรับการเรียง', () {
      final tasks = [
        _task(id: 'มีแต่วันจบ', endDate: DateTime(2026, 6, 9)),
        _task(id: 'มีแต่วันเริ่ม', startDate: DateTime(2026, 6, 14)),
      ];

      expect(sortTasks(tasks).map((t) => t.id), [
        'มีแต่วันจบ',
        'มีแต่วันเริ่ม',
      ]);
    });
  });

  test('ยังไม่มีงานเลยทั้งแอป ไม่มีกลุ่มไหนเหลือ', () {
    expect(
      groupTasks(projects: [_project()], tasks: const [], filterId: null),
      isEmpty,
    );
  });
}
