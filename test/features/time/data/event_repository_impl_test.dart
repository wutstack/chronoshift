import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/space/data/repositories/project_repository_impl.dart';
import 'package:chronoshifts/features/time/data/repositories/event_repository_impl.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

const _nine = Duration(hours: 9);
const _ten = Duration(hours: 10);

void main() {
  late AppDatabase db;
  late ActiveOwner owner;
  late EventRepositoryImpl events;
  late ProjectRepositoryImpl projects;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    owner = ActiveOwner();
    events = EventRepositoryImpl(db, activeOwner: owner);
    projects = ProjectRepositoryImpl(db, activeOwner: owner);
  });

  tearDown(() async {
    await owner.close();
    await db.close();
  });

  Future<Event> create({
    String title = 'สแตนด์อัพทีม',
    DateTime? date,
    Duration start = _nine,
    Duration end = _ten,
    EventKind kind = EventKind.online,
    String? projectId,
    String meetingLink = '',
  }) => events.create(
    title: title,
    date: date ?? DateTime(2026, 6, 9),
    start: start,
    end: end,
    kind: kind,
    projectId: projectId,
    meetingLink: meetingLink,
  );

  group('create', () {
    test('ได้ id กับเวลาที่ตั้งให้ และอ่านกลับมาได้', () async {
      final created = await create();

      expect(created.id, isNotEmpty);
      expect(created.createdAt.isUtc, isTrue);
      expect(created.travelMinutes, 30, reason: 'ค่าตั้งต้นของเวลาเดินทาง');

      expect(await events.watchByDate(DateTime(2026, 6, 9)).first, [created]);
    });

    test('เก็บเวลาเริ่ม–จบแล้วอ่านกลับมาได้เวลาเดิม', () async {
      await create(
        start: const Duration(hours: 14, minutes: 45),
        end: const Duration(hours: 15, minutes: 30),
      );

      final event =
          (await events.watchByDate(DateTime(2026, 6, 9)).first).single;

      expect(event.start, const Duration(hours: 14, minutes: 45));
      expect(event.end, const Duration(hours: 15, minutes: 30));
    });

    test('เวลาที่ติดมากับวันที่ถูกตัดออกก่อนเก็บ', () async {
      // ถ้าปล่อยให้เวลาติดไปกับคอลัมน์วันที่ การหานัดของวันนั้นจะพลาด
      await create(date: DateTime(2026, 6, 9, 22, 15));

      final found = await events.watchByDate(DateTime(2026, 6, 9)).first;
      expect(found.single.date, DateTime(2026, 6, 9));
    });

    test('นัดที่สังกัดโปรเจกต์เก็บ project_id ไว้', () async {
      final project = await projects.create(name: 'สุขภาพ', color: 'pink');

      final created = await create(projectId: project.id);

      expect(created.projectId, project.id);
    });

    test('ใส่ project_id ที่ไม่มีจริงไม่ได้ — foreign key กันไว้', () async {
      await expectLater(
        create(projectId: 'ไม่มีอยู่จริง'),
        throwsA(anything),
      );
    });

    test('เวลาจบมาก่อนเวลาเริ่มถูก CHECK ของตารางกันไว้', () async {
      // ชั้น domain กันอยู่แล้ว นี่คือด่านสุดท้ายเผื่อมีคนเรียก repo ตรง ๆ
      await expectLater(
        create(start: _ten, end: _nine),
        throwsA(anything),
      );
    });
  });

  group('watchByDate', () {
    test('ได้แต่นัดของวันที่ขอ', () async {
      await create(title: 'วันนี้', date: DateTime(2026, 6, 9));
      await create(title: 'พรุ่งนี้', date: DateTime(2026, 6, 10));

      final found = await events.watchByDate(DateTime(2026, 6, 9)).first;

      expect(found.map((e) => e.title), ['วันนี้']);
    });

    test('เรียงตามเวลาเริ่ม ไม่ใช่ตามลำดับที่บันทึก', () async {
      await create(
        title: 'บ่าย',
        start: const Duration(hours: 14),
        end: const Duration(hours: 15),
      );
      await create(title: 'เช้า');
      await create(
        title: 'เที่ยง',
        start: const Duration(hours: 12),
        end: const Duration(hours: 13),
      );

      final found = await events.watchByDate(DateTime(2026, 6, 9)).first;

      expect(found.map((e) => e.title), ['เช้า', 'เที่ยง', 'บ่าย']);
    });

    test('เวลาเริ่มเท่ากันเรียงตามเวลาที่สร้าง ลำดับจะได้ไม่สลับ', () async {
      await create(title: 'จดก่อน');
      await create(title: 'จดทีหลัง');

      final found = await events.watchByDate(DateTime(2026, 6, 9)).first;

      expect(found.map((e) => e.title), ['จดก่อน', 'จดทีหลัง']);
    });

    test('ปล่อยค่าใหม่เองเมื่อมีนัดเพิ่มในวันนั้น', () async {
      final emissions = <int>[];
      final subscription = events
          .watchByDate(DateTime(2026, 6, 9))
          .listen((events) => emissions.add(events.length));

      await pumpEventQueue();
      await create();
      await pumpEventQueue();
      await create(date: DateTime(2026, 6, 12));
      await pumpEventQueue();

      await subscription.cancel();

      // drift ล้าง cache ทีละ "ตาราง" ไม่ใช่ทีละแถว การเพิ่มนัดของวันที่ 12
      // จึงทำให้ query ของวันที่ 9 วิ่งใหม่และปล่อยค่าเดิมออกมาซ้ำ — เนื้อยัง
      // ถูก ไม่ใช่บั๊ก แต่ถ้าวันไหนต้องประหยัดการวาดจอ ให้เติม .distinct()
      // ที่ repository ไม่ใช่ให้แต่ละหน้าไปกันเอง
      expect(emissions, [0, 1, 1]);
    });
  });

  group('watchBetween', () {
    test('ได้นัดทุกวันในช่วง รวมวันแรกกับวันสุดท้าย', () async {
      await create(title: 'ก่อนช่วง', date: DateTime(2026, 11, 29));
      await create(
        title: 'อาทิตย์บ่าย',
        date: DateTime(2026, 12, 6),
        start: const Duration(hours: 14),
        end: const Duration(hours: 15),
      );
      await create(title: 'จันทร์', date: DateTime(2026, 11, 30));
      await create(title: 'อาทิตย์เช้า', date: DateTime(2026, 12, 6));
      await create(title: 'หลังช่วง', date: DateTime(2026, 12, 7));

      final found = await events
          .watchBetween(DateTime(2026, 11, 30), DateTime(2026, 12, 6))
          .first;

      expect(found.map((e) => e.title), [
        'จันทร์',
        'อาทิตย์เช้า',
        'อาทิตย์บ่าย',
      ]);
    });

    test('เวลาที่ติดมากับขอบของช่วงไม่ทำให้วันสุดท้ายหลุด', () async {
      await create(title: 'วันสุดท้าย', date: DateTime(2026, 12, 6));

      final found = await events
          .watchBetween(
            DateTime(2026, 11, 30, 18),
            DateTime(2026, 12, 6, 0, 0, 1),
          )
          .first;

      expect(found.map((e) => e.title), ['วันสุดท้าย']);
    });

    test('ช่วงข้ามเดือนและปีเทียบเป็นวัน ไม่ใช่เป็นข้อความตัวเลขวัน', () async {
      await create(title: '31 ธ.ค.', date: DateTime(2026, 12, 31));
      await create(title: '3 ม.ค.', date: DateTime(2027, 1, 3));
      await create(title: '4 ม.ค.', date: DateTime(2027, 1, 4));

      final found = await events
          .watchBetween(DateTime(2026, 12, 28), DateTime(2027, 1, 3))
          .first;

      expect(found.map((e) => e.title), ['31 ธ.ค.', '3 ม.ค.']);
    });

    test('นัดที่ลบแล้วไม่ขึ้น และปล่อยค่าใหม่เองเมื่อข้อมูลเปลี่ยน', () async {
      final emissions = <List<String>>[];
      final subscription = events
          .watchBetween(DateTime(2026, 11, 30), DateTime(2026, 12, 6))
          .listen((found) => emissions.add([for (final e in found) e.title]));

      await pumpEventQueue();
      final created = await create(title: 'ศุกร์', date: DateTime(2026, 12, 4));
      await pumpEventQueue();
      await events.delete(created.id);
      await pumpEventQueue();
      await subscription.cancel();

      expect(emissions, [
        <String>[],
        ['ศุกร์'],
        <String>[],
      ]);
    });

    test('นัดของเจ้าของคนอื่นไม่ขึ้น', () async {
      await create(title: 'ของ Guest', date: DateTime(2026, 12, 4));
      owner.setUserId('user-b');

      final found = await events
          .watchBetween(DateTime(2026, 11, 30), DateTime(2026, 12, 6))
          .first;

      expect(found, isEmpty);
    });
  });

  group('update', () {
    test('บันทึกค่าใหม่และเลื่อน updatedAt', () async {
      final created = await create();

      await events.update(
        created.copyWith(
          title: 'พบลูกค้า',
          kind: EventKind.onsite,
          travelMinutes: 45,
        ),
      );

      final event =
          (await events.watchByDate(DateTime(2026, 6, 9)).first).single;
      expect(event.title, 'พบลูกค้า');
      expect(event.kind, EventKind.onsite);
      expect(event.travelMinutes, 45);
      expect(
        event.updatedAt.isBefore(created.updatedAt),
        isFalse,
        reason: 'updatedAt ต้องไม่ถอยหลัง',
      );
    });

    test('ย้ายนัดไปวันอื่นแล้วหลุดจากรายการของวันเดิม', () async {
      final created = await create();

      await events.update(created.copyWith(date: DateTime(2026, 6, 12)));

      expect(await events.watchByDate(DateTime(2026, 6, 9)).first, isEmpty);
      expect(
        await events.watchByDate(DateTime(2026, 6, 12)).first,
        hasLength(1),
      );
    });
  });

  test('delete เอานัดออกจากรายการ', () async {
    final created = await create();

    await events.delete(created.id);

    expect(await events.watchByDate(DateTime(2026, 6, 9)).first, isEmpty);
  });

  test('ลบโปรเจกต์แล้วนัดยังอยู่ แค่ไม่สังกัดใคร', () async {
    // นัดที่ผู้ใช้จดไว้คือของจริงในปฏิทินของเขา ไม่ใช่ของแถมของโปรเจกต์
    final project = await projects.create(name: 'สุขภาพ', color: 'pink');
    await create(projectId: project.id);

    await projects.delete(project.id);

    final event = (await events.watchByDate(DateTime(2026, 6, 9)).first).single;
    expect(event.projectId, isNull);
  });

  test('แถวที่มีเวลาอ่านไม่ออกทำให้ query ดัง ไม่ใช่เป็นเที่ยงคืน', () async {
    // เขียนค่าเสียเข้าไปตรง ๆ เลี่ยง converter เพื่อพิสูจน์ว่า parseDayTime
    // ไม่ได้กลืน error แล้วให้ผู้ใช้เห็นนัดผิดเวลา
    await db.customStatement(
      'INSERT INTO events (id, title, event_date, start_time, end_time, '
      'kind, meeting_link, travel_minutes, created_at, updated_at) VALUES '
      "('bad', 'เสีย', '2026-06-09', 'ab:cd', 'ab:cd', 'online', '', 30, "
      "'2026-06-09T00:00:00.000Z', '2026-06-09T00:00:00.000Z')",
    );

    await expectLater(
      events.watchByDate(DateTime(2026, 6, 9)).first,
      throwsFormatException,
    );
  });

  group('ช่องเตือน (v9)', () {
    final day = DateTime(2026, 6, 9);

    test('ไม่ระบุ ได้เตือนก่อน 15 นาทีและไม่ปลุก', () async {
      final created = await create();

      expect(created.reminderMinutes, 15);
      expect(created.alarm, isFalse);
      final read = (await events.watchByDate(day).first).single;
      expect(read.reminderMinutes, 15);
      expect(read.alarm, isFalse);
    });

    test('เก็บไม่เตือน (null) กับปลุก แล้วอ่านกลับได้', () async {
      await events.create(
        title: 'สอบ',
        date: day,
        start: _nine,
        end: _ten,
        kind: EventKind.onsite,
        reminderMinutes: null,
        alarm: true,
      );

      final read = (await events.watchByDate(day).first).single;
      expect(read.reminderMinutes, isNull);
      expect(read.alarm, isTrue);
    });

    test('แก้ช่องเตือนได้ แก้ช่องอื่นผ่าน copyWith ค่าเตือนไม่หาย', () async {
      final created = await create();

      await events.update(created.copyWith(reminderMinutes: 60, alarm: true));
      final changed = (await events.watchByDate(day).first).single;
      expect(changed.reminderMinutes, 60);
      expect(changed.alarm, isTrue);

      await events.update(changed.copyWith(title: 'ชื่อใหม่'));
      final renamed = (await events.watchByDate(day).first).single;
      expect(renamed.title, 'ชื่อใหม่');
      expect(renamed.reminderMinutes, 60);
      expect(renamed.alarm, isTrue);

      await events.update(renamed.copyWith(reminderMinutes: null));
      expect(
        (await events.watchByDate(day).first).single.reminderMinutes,
        isNull,
      );
    });
  });
}
