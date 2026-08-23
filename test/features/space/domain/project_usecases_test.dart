import 'package:chronoshifts/core/domain/date_range.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/repositories/project_repository.dart';
import 'package:chronoshifts/features/space/domain/usecases/project_usecases.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockProjectRepository extends Mock implements ProjectRepository {}

Project _project({
  String id = 'p1',
  String name = 'รีแบรนด์เว็บไซต์',
  DateTime? startDate,
  DateTime? endDate,
}) {
  final now = DateTime.utc(2026, 8, 23);
  return Project(
    id: id,
    name: name,
    color: 'purple',
    createdAt: now,
    updatedAt: now,
    startDate: startDate,
    endDate: endDate,
  );
}

void main() {
  late _MockProjectRepository repository;

  setUpAll(() {
    // mocktail ต้องรู้จักค่าสำรองของชนิดที่ใช้กับ any()
    registerFallbackValue(_project());
  });

  setUp(() {
    repository = _MockProjectRepository();
  });

  group('WatchProjects', () {
    test('ส่งต่อ stream จาก repository', () {
      final projects = [_project()];
      when(repository.watchAll).thenAnswer((_) => Stream.value(projects));

      expect(WatchProjects(repository)(), emits(projects));
    });
  });

  group('CreateProject', () {
    setUp(() {
      when(
        () => repository.create(
          name: any(named: 'name'),
          color: any(named: 'color'),
          startDate: any(named: 'startDate'),
          endDate: any(named: 'endDate'),
        ),
      ).thenAnswer((_) async => _project());
    });

    test('ตัดช่องว่างหัวท้ายของชื่อก่อนบันทึก', () async {
      await CreateProject(repository)(
        name: '  งานบ้าน  ',
        color: 'amber',
      );

      verify(
        () => repository.create(
          name: 'งานบ้าน',
          color: 'amber',
        ),
      ).called(1);
    });

    test('ช่วงวันที่ผิด โยน exception และไม่แตะ repository', () async {
      await expectLater(
        () => CreateProject(repository)(
          name: 'งานบ้าน',
          color: 'amber',
          startDate: DateTime(2026, 6, 14),
          endDate: DateTime(2026, 6, 9),
        ),
        throwsA(isA<InvalidDateRangeException>()),
      );

      verifyNever(
        () => repository.create(
          name: any(named: 'name'),
          color: any(named: 'color'),
          startDate: any(named: 'startDate'),
          endDate: any(named: 'endDate'),
        ),
      );
    });
  });

  group('UpdateProject', () {
    setUp(() {
      when(() => repository.update(any())).thenAnswer((_) async {});
    });

    test('ตัดช่องว่างหัวท้ายของชื่อก่อนบันทึก', () async {
      await UpdateProject(repository)(_project(name: '  ชื่อใหม่  '));

      final saved =
          verify(() => repository.update(captureAny())).captured.single
              as Project;
      expect(saved.name, 'ชื่อใหม่');
    });

    test('ช่วงวันที่ผิด โยน exception และไม่แตะ repository', () async {
      await expectLater(
        () => UpdateProject(repository)(
          _project(
            startDate: DateTime(2026, 6, 14),
            endDate: DateTime(2026, 6, 9),
          ),
        ),
        throwsA(isA<InvalidDateRangeException>()),
      );

      verifyNever(() => repository.update(any()));
    });
  });

  group('DeleteProject', () {
    test('ส่ง id ต่อให้ repository', () async {
      when(() => repository.delete(any())).thenAnswer((_) async {});

      await DeleteProject(repository)('p1');

      verify(() => repository.delete('p1')).called(1);
    });
  });
}
