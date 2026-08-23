import 'package:chronoshifts/core/domain/date_range.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/repositories/project_repository.dart';

/// เฝ้าดูโปรเจกต์ทั้งหมด — ปล่อยค่าใหม่ทุกครั้งที่ข้อมูลเปลี่ยน
class WatchProjects {
  const WatchProjects(this._repository);

  final ProjectRepository _repository;

  Stream<List<Project>> call() => _repository.watchAll();
}

/// สร้างโปรเจกต์ใหม่
class CreateProject {
  const CreateProject(this._repository);

  final ProjectRepository _repository;

  Future<Project> call({
    required String name,
    required String color,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    assertValidDateRange(startDate, endDate);
    return _repository.create(
      name: name.trim(),
      color: color,
      startDate: startDate,
      endDate: endDate,
    );
  }
}

/// บันทึกการแก้ไขโปรเจกต์
class UpdateProject {
  const UpdateProject(this._repository);

  final ProjectRepository _repository;

  Future<void> call(Project project) {
    assertValidDateRange(project.startDate, project.endDate);
    return _repository.update(project.copyWith(name: project.name.trim()));
  }
}

/// ลบโปรเจกต์ — งานที่สังกัดอยู่จะตกกลับกล่องเข้า (ticket 04)
class DeleteProject {
  const DeleteProject(this._repository);

  final ProjectRepository _repository;

  Future<void> call(String id) => _repository.delete(id);
}
