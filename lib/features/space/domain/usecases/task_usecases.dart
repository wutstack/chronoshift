import 'package:chronoshifts/core/domain/date_range.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/domain/repositories/task_repository.dart';

/// เฝ้าดูงานทั้งหมด — ปล่อยค่าใหม่ทุกครั้งที่ข้อมูลเปลี่ยน
class WatchTasks {
  const WatchTasks(this._repository);

  final TaskRepository _repository;

  Stream<List<Task>> call() => _repository.watchAll();
}

/// สร้างงานใหม่
class CreateTask {
  const CreateTask(this._repository);

  final TaskRepository _repository;

  Future<Task> call({
    required String title,
    String? projectId,
    DateTime? startDate,
    DateTime? endDate,
    String detail = '',
    String note = '',
  }) {
    assertValidDateRange(startDate, endDate);
    return _repository.create(
      title: title.trim(),
      projectId: projectId,
      startDate: startDate,
      endDate: endDate,
      detail: detail.trim(),
      note: note.trim(),
    );
  }
}

/// บันทึกการแก้ไขงาน
class UpdateTask {
  const UpdateTask(this._repository);

  final TaskRepository _repository;

  Future<void> call(Task task) {
    assertValidDateRange(task.startDate, task.endDate);
    return _repository.update(
      task.copyWith(
        title: task.title.trim(),
        detail: task.detail.trim(),
        note: task.note.trim(),
      ),
    );
  }
}

/// ลบงานทิ้ง
class DeleteTask {
  const DeleteTask(this._repository);

  final TaskRepository _repository;

  Future<void> call(String id) => _repository.delete(id);
}

/// ติ๊กว่างานเสร็จ/ยังไม่เสร็จ
///
/// แยกจาก [UpdateTask] เพราะเป็นการกดครั้งเดียวจากการ์ด ไม่ใช่การบันทึกฟอร์ม
/// ทั้งใบ จุดเรียกจึงไม่ต้องรู้ว่าต้องพลิกค่าไหน และไม่ต้องแบกกติกาช่วงวันที่
/// ของงานที่ผู้ใช้ไม่ได้แตะมาด้วย
class ToggleTaskDone {
  const ToggleTaskDone(this._repository);

  final TaskRepository _repository;

  Future<void> call(Task task) =>
      _repository.update(task.copyWith(done: !task.done));
}
