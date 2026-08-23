// mocktail เทียบ named argument ทุกตัวที่ signature มี การเขียนค่าเริ่มต้น
// ออกมาตรง ๆ จึงเป็น "ข้อความที่ยืนยัน" ไม่ใช่ของเกิน
// ignore_for_file: avoid_redundant_argument_values

import 'package:chronoshifts/core/domain/date_range.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/domain/repositories/task_repository.dart';
import 'package:chronoshifts/features/space/domain/usecases/task_usecases.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockTaskRepository extends Mock implements TaskRepository {}

Task _task({
  String title = 'ออกแบบหน้าแรก',
  String? projectId,
  DateTime? startDate,
  DateTime? endDate,
  String detail = '',
  String note = '',
}) {
  final now = DateTime.utc(2026, 8, 23);
  return Task(
    id: 't1',
    title: title,
    done: false,
    projectId: projectId,
    startDate: startDate,
    endDate: endDate,
    detail: detail,
    note: note,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  late _MockTaskRepository repository;

  setUpAll(() {
    registerFallbackValue(_task());
  });

  setUp(() {
    repository = _MockTaskRepository();
    when(
      () => repository.create(
        title: any(named: 'title'),
        projectId: any(named: 'projectId'),
        startDate: any(named: 'startDate'),
        endDate: any(named: 'endDate'),
        detail: any(named: 'detail'),
        note: any(named: 'note'),
      ),
    ).thenAnswer((_) async => _task());
    when(() => repository.update(any())).thenAnswer((_) async {});
    when(() => repository.delete(any())).thenAnswer((_) async {});
  });

  group('CreateTask', () {
    test('ตัดช่องว่างหัวท้ายของชื่อ รายละเอียด และหมายเหตุ', () async {
      await CreateTask(repository)(
        title: '  ซื้อของเข้าบ้าน  ',
        detail: '  นม ไข่  ',
        note: '  รอเงินเดือน  ',
      );

      verify(
        () => repository.create(
          title: 'ซื้อของเข้าบ้าน',
          projectId: null,
          startDate: null,
          endDate: null,
          detail: 'นม ไข่',
          note: 'รอเงินเดือน',
        ),
      ).called(1);
    });

    test('ไม่ระบุโปรเจกต์ = เข้ากล่องเข้า', () async {
      await CreateTask(repository)(title: 'จองตั๋ว');

      verify(
        () => repository.create(
          title: 'จองตั๋ว',
          projectId: null,
          startDate: null,
          endDate: null,
          detail: '',
          note: '',
        ),
      ).called(1);
    });

    test('วันจบมาก่อนวันเริ่ม โยนทิ้งและไม่แตะฐานข้อมูล', () async {
      await expectLater(
        () => CreateTask(repository)(
          title: 'รีวิวกับทีม',
          startDate: DateTime(2026, 6, 14),
          endDate: DateTime(2026, 6, 9),
        ),
        throwsA(isA<InvalidDateRangeException>()),
      );

      verifyNever(
        () => repository.create(
          title: any(named: 'title'),
          projectId: any(named: 'projectId'),
          startDate: any(named: 'startDate'),
          endDate: any(named: 'endDate'),
          detail: any(named: 'detail'),
          note: any(named: 'note'),
        ),
      );
    });

    test('วันเริ่มเท่ากับวันจบใช้ได้', () async {
      final day = DateTime(2026, 6, 9);

      await CreateTask(repository)(
        title: 'ซื้อของเข้าบ้าน',
        startDate: day,
        endDate: day,
      );

      verify(
        () => repository.create(
          title: 'ซื้อของเข้าบ้าน',
          projectId: null,
          startDate: day,
          endDate: day,
          detail: '',
          note: '',
        ),
      ).called(1);
    });
  });

  group('UpdateTask', () {
    test('ตัดช่องว่างก่อนบันทึก', () async {
      await UpdateTask(repository)(
        _task(title: '  ชื่อใหม่  ', detail: '  ราย  ', note: '  โน้ต  '),
      );

      final saved =
          verify(() => repository.update(captureAny())).captured.single as Task;
      expect(saved.title, 'ชื่อใหม่');
      expect(saved.detail, 'ราย');
      expect(saved.note, 'โน้ต');
    });

    test('ช่วงวันที่ผิด โยนทิ้งและไม่แตะฐานข้อมูล', () async {
      await expectLater(
        () => UpdateTask(repository)(
          _task(
            startDate: DateTime(2026, 6, 14),
            endDate: DateTime(2026, 6, 9),
          ),
        ),
        throwsA(isA<InvalidDateRangeException>()),
      );

      verifyNever(() => repository.update(any()));
    });
  });

  group('ToggleTaskDone', () {
    test('งานที่ยังไม่เสร็จ กลายเป็นเสร็จ', () async {
      await ToggleTaskDone(repository)(_task());

      final saved =
          verify(() => repository.update(captureAny())).captured.single as Task;
      expect(saved.done, isTrue);
    });

    test('งานที่เสร็จแล้ว ติ๊กซ้ำแล้วกลับไปยังไม่เสร็จ', () async {
      await ToggleTaskDone(repository)(_task().copyWith(done: true));

      final saved =
          verify(() => repository.update(captureAny())).captured.single as Task;
      expect(saved.done, isFalse);
    });

    test(
      'ห้าม delegate ผ่าน UpdateTask — งานที่ช่วงวันที่เพี้ยนต้องยังติ๊กได้',
      () async {
        // งานเก่าที่ข้อมูลเพี้ยนอยู่แล้ว ต้องยังติ๊กเสร็จได้
        // ไม่งั้นผู้ใช้จะเจองานที่ปิดไม่ลงโดยไม่รู้สาเหตุ
        await ToggleTaskDone(repository)(
          _task(
            startDate: DateTime(2026, 6, 14),
            endDate: DateTime(2026, 6, 9),
          ),
        );

        verify(() => repository.update(any())).called(1);
      },
    );

    test('ไม่แตะฟิลด์อื่นนอกจาก done', () async {
      final original = _task(title: 'ออกแบบหน้าแรก', note: 'รอโลโก้');

      await ToggleTaskDone(repository)(original);

      final saved =
          verify(() => repository.update(captureAny())).captured.single as Task;
      expect(saved, original.copyWith(done: true));
    });
  });

  test('WatchTasks ส่งต่อ stream ของ repository', () {
    when(repository.watchAll).thenAnswer((_) => Stream.value([_task()]));

    expect(WatchTasks(repository)(), emits([_task()]));
  });

  test('DeleteTask ส่งต่อ id', () async {
    await DeleteTask(repository)('t1');

    verify(() => repository.delete('t1')).called(1);
  });
}
