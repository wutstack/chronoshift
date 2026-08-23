import 'package:bloc_test/bloc_test.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/repositories/project_repository.dart';
import 'package:chronoshifts/features/space/domain/usecases/project_usecases.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/projects_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockProjectRepository extends Mock implements ProjectRepository {}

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

void main() {
  late _MockProjectRepository repository;

  setUpAll(() {
    registerFallbackValue(_project());
  });

  setUp(() {
    repository = _MockProjectRepository();
  });

  ProjectsCubit buildCubit() => ProjectsCubit(
    watchProjects: WatchProjects(repository),
    createProject: CreateProject(repository),
    updateProject: UpdateProject(repository),
    deleteProject: DeleteProject(repository),
  );

  group('ProjectsCubit', () {
    test('เริ่มที่สถานะกำลังโหลด', () {
      when(repository.watchAll).thenAnswer((_) => const Stream.empty());
      expect(buildCubit().state, const ProjectsState.loading());
    });

    blocTest<ProjectsCubit, ProjectsState>(
      'ปล่อยรายการใหม่ทุกครั้งที่ stream ของ repository เปลี่ยน',
      setUp: () {
        when(repository.watchAll).thenAnswer(
          (_) => Stream.fromIterable([
            <Project>[],
            [_project()],
          ]),
        );
      },
      build: buildCubit,
      act: (cubit) => cubit.start(),
      expect: () => [
        const ProjectsState.loaded([]),
        ProjectsState.loaded([_project()]),
      ],
    );

    blocTest<ProjectsCubit, ProjectsState>(
      'เรียก start ซ้ำ ไม่ subscribe ซ้ำ',
      setUp: () {
        when(repository.watchAll).thenAnswer((_) => Stream.value([_project()]));
      },
      build: buildCubit,
      act: (cubit) => cubit
        ..start()
        ..start(),
      expect: () => [
        ProjectsState.loaded([_project()]),
      ],
    );

    test('create ส่งต่อให้ use case', () async {
      when(repository.watchAll).thenAnswer((_) => const Stream.empty());
      when(
        () => repository.create(
          name: any(named: 'name'),
          color: any(named: 'color'),
          startDate: any(named: 'startDate'),
          endDate: any(named: 'endDate'),
        ),
      ).thenAnswer((_) async => _project());

      await buildCubit().create(name: 'ใหม่', color: 'green');

      verify(
        () => repository.create(name: 'ใหม่', color: 'green'),
      ).called(1);
    });

    test('update และ delete ส่งต่อให้ use case', () async {
      when(repository.watchAll).thenAnswer((_) => const Stream.empty());
      when(() => repository.update(any())).thenAnswer((_) async {});
      when(() => repository.delete(any())).thenAnswer((_) async {});

      final cubit = buildCubit();
      await cubit.update(_project(name: 'แก้แล้ว'));
      await cubit.delete('p1');

      verify(() => repository.update(any())).called(1);
      verify(() => repository.delete('p1')).called(1);
    });
  });

  group('ProjectFilterCubit', () {
    test('เริ่มที่ "ทั้งหมด"', () {
      expect(ProjectFilterCubit().state, isNull);
    });

    blocTest<ProjectFilterCubit, String?>(
      'เลือกโปรเจกต์แล้วกลับมาทั้งหมดได้',
      build: ProjectFilterCubit.new,
      act: (cubit) => cubit
        ..select('p1')
        ..selectAll(),
      expect: () => ['p1', null],
    );

    blocTest<ProjectFilterCubit, String?>(
      'ลบโปรเจกต์ที่กรองอยู่ ตัวกรองต้องถูกล้าง',
      build: ProjectFilterCubit.new,
      seed: () => 'p1',
      act: (cubit) => cubit.clearIfSelected('p1'),
      expect: () => [null],
    );

    blocTest<ProjectFilterCubit, String?>(
      'ลบโปรเจกต์อื่น ตัวกรองไม่ขยับ',
      build: ProjectFilterCubit.new,
      seed: () => 'p1',
      act: (cubit) => cubit.clearIfSelected('p2'),
      expect: () => <String?>[],
    );
  });
}
