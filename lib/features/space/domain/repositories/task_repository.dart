import 'package:chronoshifts/features/space/domain/entities/task.dart';

/// สัญญาของชั้นข้อมูลสำหรับงาน
///
/// การอ่านคืนเป็น `Stream` ด้วยเหตุผลเดียวกับโปรเจกต์: ไทม์ไลน์และมุมมองวัน
/// ต้องเห็นการแก้จาก Space ทันทีโดยไม่ต้องมีใครสั่งรีโหลด
abstract interface class TaskRepository {
  /// งานทั้งหมด เรียงตามเวลาที่สร้าง
  Stream<List<Task>> watchAll();

  /// สร้างงานใหม่ คืนตัวที่สร้างพร้อม id และเวลาที่ตั้งให้แล้ว
  Future<Task> create({
    required String title,
    String? projectId,
    DateTime? startDate,
    DateTime? endDate,
    String detail,
    String note,
  });

  /// บันทึกการแก้ไข (อัปเดต `updatedAt` ให้เอง)
  Future<void> update(Task task);

  Future<void> delete(String id);
}
