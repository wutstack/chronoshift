import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/space/data/repositories/project_repository_impl.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ActiveOwner owner;
  late ProjectRepositoryImpl repository;

  setUp(() {
    // ฐานข้อมูลจริงในหน่วยความจำ — ได้ทดสอบ SQL จริงโดยไม่ต้อง mock DAO
    db = AppDatabase(NativeDatabase.memory());
    owner = ActiveOwner();
    repository = ProjectRepositoryImpl(db, activeOwner: owner);
  });

  tearDown(() async {
    await owner.close();
    await db.close();
  });

  group('create', () {
    test('ได้ id กับเวลาที่ตั้งให้ และอ่านกลับมาได้', () async {
      final created = await repository.create(
        name: 'รีแบรนด์เว็บไซต์',
        color: 'purple',
      );

      expect(created.id, isNotEmpty);
      expect(created.createdAt.isUtc, isTrue);
      expect(created.updatedAt, created.createdAt);

      final all = await repository.watchAll().first;
      expect(all, [created]);
    });

    test('เก็บช่วงวันที่แล้วอ่านกลับมาได้วันเดิม', () async {
      await repository.create(
        name: 'แอปมือถือ Q3',
        color: 'green',
        startDate: DateTime(2026, 6, 9),
        endDate: DateTime(2026, 7, 2),
      );

      final project = (await repository.watchAll().first).single;

      expect(project.startDate, DateTime(2026, 6, 9));
      expect(project.endDate, DateTime(2026, 7, 2));
    });

    test('สีที่ผู้ใช้เลือกเองเก็บเป็น hex ได้', () async {
      await repository.create(name: 'สุขภาพ', color: '#7B61E0');

      final project = (await repository.watchAll().first).single;
      expect(project.color, '#7B61E0');
    });
  });

  group('watchAll', () {
    test('เรียงตามเวลาที่สร้าง', () async {
      final first = await repository.create(name: 'หนึ่ง', color: 'green');
      final second = await repository.create(name: 'สอง', color: 'pink');

      final all = await repository.watchAll().first;
      expect(all.map((p) => p.id), [first.id, second.id]);
    });

    test('ปล่อยค่าใหม่เองทุกครั้งที่ข้อมูลเปลี่ยน', () async {
      final emissions = <int>[];
      final subscription = repository.watchAll().listen(
        (projects) => emissions.add(projects.length),
      );

      await pumpEventQueue();
      final project = await repository.create(name: 'หนึ่ง', color: 'green');
      await pumpEventQueue();
      await repository.delete(project.id);
      await pumpEventQueue();

      await subscription.cancel();
      expect(emissions, [0, 1, 0]);
    });
  });

  group('update', () {
    test('เปลี่ยนค่าที่แก้ และเลื่อน updatedAt ให้ใหม่กว่าเดิม', () async {
      final created = await repository.create(name: 'ชื่อเก่า', color: 'green');

      await repository.update(created.copyWith(name: 'ชื่อใหม่'));

      final updated = (await repository.watchAll().first).single;
      expect(updated.name, 'ชื่อใหม่');
      expect(updated.createdAt, created.createdAt);
      expect(
        updated.updatedAt.isBefore(created.updatedAt),
        isFalse,
        reason: 'updatedAt ต้องไม่ถอยหลัง',
      );
    });
  });

  group('delete', () {
    test('ลบแล้วหายจากรายการ', () async {
      final created = await repository.create(name: 'ลบฉัน', color: 'amber');

      await repository.delete(created.id);

      expect(await repository.watchAll().first, isEmpty);
    });

    test('ลบ id ที่ไม่มีอยู่ ไม่พังและไม่กระทบตัวอื่น', () async {
      await repository.create(name: 'อยู่ต่อ', color: 'amber');

      await repository.delete('ไม่มีอยู่จริง');

      expect(await repository.watchAll().first, hasLength(1));
    });
  });
}
