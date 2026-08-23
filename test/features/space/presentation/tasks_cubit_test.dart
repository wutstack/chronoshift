// mocktail เทียบ named argument ทุกตัวที่ signature มี การเขียนค่าเริ่มต้น
// ออกมาตรง ๆ จึงเป็น "ข้อความที่ยืนยัน" ไม่ใช่ของเกิน
// ignore_for_file: avoid_redundant_argument_values

import 'package:bloc_test/bloc_test.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/domain/repositories/task_repository.dart';
import 'package:chronoshifts/features/space/domain/usecases/task_usecases.dart';
import 'package:chronoshifts/features/space/presentation/cubit/tasks_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockTaskRepository extends Mock implements TaskRepository {}

Task _task({String id = 't1', String title = 'ออกแบบหน้าแรก'}) {
  final now = DateTime.utc(2026, 8, 23);
  return Task(
    id: id,
    title: title,
    done: false,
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
  });

  TasksCubit buildCubit() => TasksCubit(
    watchTasks: WatchTasks(repository),
    createTask: CreateTask(repository),
    updateTask: UpdateTask(repository),
    deleteTask: DeleteTask(repository),
    toggleTaskDone: ToggleTaskDone(repository),
  );

  test('เริ่มที่สถานะกำลังโหลด', () {
    when(repository.watchAll).thenAnswer((_) => const Stream.empty());
    expect(buildCubit().state, const TasksState.loading());
  });

  blocTest<TasksCubit, TasksState>(
    'ปล่อยรายการใหม่ทุกครั้งที่ stream ของ repository เปลี่ยน',
    setUp: () {
      when(repository.watchAll).thenAnswer(
        (_) => Stream.fromIterable([
          <Task>[],
          [_task()],
        ]),
      );
    },
    build: buildCubit,
    act: (cubit) => cubit.start(),
    expect: () => [
      const TasksState.loaded([]),
      TasksState.loaded([_task()]),
    ],
  );

  blocTest<TasksCubit, TasksState>(
    'เรียก start ซ้ำ ไม่ subscribe ซ้ำ',
    setUp: () {
      when(repository.watchAll).thenAnswer((_) => Stream.value([_task()]));
    },
    build: buildCubit,
    act: (cubit) => cubit
      ..start()
      ..start(),
    expect: () => [
      TasksState.loaded([_task()]),
    ],
  );

  test('create ส่งต่อให้ use case พร้อมโปรเจกต์ที่เลือก', () async {
    when(repository.watchAll).thenAnswer((_) => const Stream.empty());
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

    await buildCubit().create(title: 'งานใหม่', projectId: 'p1');

    verify(
      () => repository.create(
        title: 'งานใหม่',
        projectId: 'p1',
        startDate: null,
        endDate: null,
        detail: '',
        note: '',
      ),
    ).called(1);
  });

  blocTest<TasksCubit, TasksState>(
    'ติ๊กแล้วเขียนงานตัวที่ถูกลง repository',
    setUp: () {
      final tasks = [_task(), _task(id: 't2', title: 'อีกงาน')];
      // stream ของ repository เป็นตัวป้อน state ไม่ใช่ค่าที่ cubit ปั้นเอง
      // ตรงนี้จำลองว่าฐานข้อมูลปล่อยชุดใหม่กลับมาหลังเขียน
      when(repository.watchAll).thenAnswer(
        (_) => Stream.fromIterable([
          tasks,
          [tasks.first.copyWith(done: true), tasks.last],
        ]),
      );
      when(() => repository.update(any())).thenAnswer((_) async {});
    },
    build: buildCubit,
    act: (cubit) async {
      cubit.start();
      await cubit.toggleDone(_task());
    },
    expect: () => [
      TasksState.loaded([_task(), _task(id: 't2', title: 'อีกงาน')]),
      TasksState.loaded([
        _task().copyWith(done: true),
        _task(id: 't2', title: 'อีกงาน'),
      ]),
    ],
    verify: (_) {
      final saved =
          verify(() => repository.update(captureAny())).captured.single as Task;
      expect(saved.id, 't1');
      expect(saved.done, isTrue);
    },
  );

  test('update และ delete ส่งต่อให้ use case', () async {
    when(repository.watchAll).thenAnswer((_) => const Stream.empty());
    when(() => repository.update(any())).thenAnswer((_) async {});
    when(() => repository.delete(any())).thenAnswer((_) async {});

    final cubit = buildCubit();
    await cubit.update(_task(title: 'แก้แล้ว'));
    await cubit.delete('t1');

    verify(() => repository.update(any())).called(1);
    verify(() => repository.delete('t1')).called(1);
  });
}
