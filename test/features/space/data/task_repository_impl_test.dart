import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/space/data/repositories/project_repository_impl.dart';
import 'package:chronoshifts/features/space/data/repositories/task_repository_impl.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ActiveOwner owner;
  late TaskRepositoryImpl tasks;
  late ProjectRepositoryImpl projects;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    owner = ActiveOwner();
    tasks = TaskRepositoryImpl(db, activeOwner: owner);
    projects = ProjectRepositoryImpl(db, activeOwner: owner);
  });

  tearDown(() async {
    await owner.close();
    await db.close();
  });

  group('create', () {
    test('ได้ id กับเวลาที่ตั้งให้ และอ่านกลับมาได้', () async {
      final created = await tasks.create(title: 'ออกแบบหน้าแรก');

      expect(created.id, isNotEmpty);
      expect(created.done, isFalse);
      expect(created.projectId, isNull, reason: 'ไม่ระบุ = อยู่กล่องเข้า');
      expect(created.createdAt.isUtc, isTrue);

      expect(await tasks.watchAll().first, [created]);
    });

    test('เก็บช่วงวันที่แล้วอ่านกลับมาได้วันเดิม', () async {
      await tasks.create(
        title: 'ทำ prototype',
        startDate: DateTime(2026, 6, 9),
        endDate: DateTime(2026, 7, 2),
      );

      final task = (await tasks.watchAll().first).single;

      expect(task.startDate, DateTime(2026, 6, 9));
      expect(task.endDate, DateTime(2026, 7, 2));
    });

    test('งานที่สังกัดโปรเจกต์เก็บ project_id ไว้', () async {
      final project = await projects.create(name: 'สุขภาพ', color: 'pink');

      await tasks.create(title: 'วิ่ง 5 กม.', projectId: project.id);

      final task = (await tasks.watchAll().first).single;
      expect(task.projectId, project.id);
    });

    test('ใส่ project_id ที่ไม่มีจริงไม่ได้ — foreign key กันไว้', () async {
      await expectLater(
        tasks.create(title: 'งานลอย', projectId: 'ไม่มีอยู่จริง'),
        throwsA(anything),
      );
    });
  });

  group('watchAll', () {
    test('เรียงตามเวลาที่สร้าง', () async {
      final first = await tasks.create(title: 'หนึ่ง');
      final second = await tasks.create(title: 'สอง');

      final all = await tasks.watchAll().first;
      expect(all.map((t) => t.id), [first.id, second.id]);
    });

    test('ปล่อยค่าใหม่เองทุกครั้งที่ข้อมูลเปลี่ยน', () async {
      final emissions = <int>[];
      final subscription = tasks.watchAll().listen(
        (list) => emissions.add(list.length),
      );

      await pumpEventQueue();
      final task = await tasks.create(title: 'หนึ่ง');
      await pumpEventQueue();
      await tasks.delete(task.id);
      await pumpEventQueue();

      await subscription.cancel();
      expect(emissions, [0, 1, 0]);
    });
  });

  group('update', () {
    test('เปลี่ยนค่าที่แก้ และ createdAt ไม่ขยับ', () async {
      final created = await tasks.create(title: 'ชื่อเก่า');

      await tasks.update(
        created.copyWith(title: 'ชื่อใหม่', note: 'รอไฟล์โลโก้'),
      );

      final updated = (await tasks.watchAll().first).single;
      expect(updated.title, 'ชื่อใหม่');
      expect(updated.note, 'รอไฟล์โลโก้');
      expect(updated.createdAt, created.createdAt);
    });

    test('ย้ายงานกลับกล่องเข้าได้ด้วยการล้าง project_id', () async {
      final project = await projects.create(name: 'งานบ้าน', color: 'amber');
      final created = await tasks.create(
        title: 'ซ่อมก๊อกน้ำ',
        projectId: project.id,
      );

      await tasks.update(created.copyWith(projectId: null));

      expect((await tasks.watchAll().first).single.projectId, isNull);
    });
  });

  group('ลบโปรเจกต์', () {
    test('งานของโปรเจกต์นั้นตกกลับกล่องเข้า ไม่หายไปด้วย', () async {
      final project = await projects.create(name: 'รีแบรนด์', color: 'purple');
      await tasks.create(title: 'ร่างโครงเว็บใหม่', projectId: project.id);
      await tasks.create(title: 'งานในกล่องเข้าอยู่แล้ว');

      await projects.delete(project.id);

      final all = await tasks.watchAll().first;
      expect(all, hasLength(2), reason: 'ห้ามลบงานตามโปรเจกต์ไปด้วย');
      expect(all.every((t) => t.projectId == null), isTrue);
    });

    test('งานของโปรเจกต์อื่นไม่ถูกแตะ', () async {
      final keep = await projects.create(name: 'อยู่ต่อ', color: 'green');
      final drop = await projects.create(name: 'ลบทิ้ง', color: 'pink');
      await tasks.create(title: 'ของที่อยู่ต่อ', projectId: keep.id);
      await tasks.create(title: 'ของที่ตกกล่องเข้า', projectId: drop.id);

      await projects.delete(drop.id);

      final all = await tasks.watchAll().first;
      expect(
        all.firstWhere((t) => t.title == 'ของที่อยู่ต่อ').projectId,
        keep.id,
      );
      expect(
        all.firstWhere((t) => t.title == 'ของที่ตกกล่องเข้า').projectId,
        isNull,
      );
    });
  });

  group('delete', () {
    test('ลบแล้วหายจากรายการ', () async {
      final created = await tasks.create(title: 'ลบฉัน');

      await tasks.delete(created.id);

      expect(await tasks.watchAll().first, isEmpty);
    });
  });
}
