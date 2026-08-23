import 'package:chronoshifts/features/space/domain/entities/project.dart';

/// สัญญาของชั้นข้อมูลสำหรับโปรเจกต์
///
/// การอ่านคืนเป็น `Stream` ไม่ใช่ `Future` เพราะข้อมูลชุดเดียวกันถูกแสดง
/// พร้อมกันหลาย Lens (Space, ไทม์ไลน์, มุมมองวัน) ให้ฐานข้อมูลเป็นตัวกระจาย
/// การเปลี่ยนแปลงเอง จะได้ไม่ต้องยิง event รีโหลดข้ามฟีเจอร์กันเอง
abstract interface class ProjectRepository {
  /// โปรเจกต์ทั้งหมด เรียงตามเวลาที่สร้าง
  Stream<List<Project>> watchAll();

  /// สร้างโปรเจกต์ใหม่ คืนตัวที่สร้างพร้อม id และเวลาที่ตั้งให้แล้ว
  Future<Project> create({
    required String name,
    required String color,
    DateTime? startDate,
    DateTime? endDate,
  });

  /// บันทึกการแก้ไข (อัปเดต `updatedAt` ให้เอง)
  Future<void> update(Project project);

  Future<void> delete(String id);
}
