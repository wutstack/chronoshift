import 'package:chronoshifts/core/database/app_database.dart';
import 'package:drift/drift.dart';

/// สร้างเงื่อนไข SQL สำหรับ owner ปัจจุบัน
///
/// Drift แยก `IS NULL` ออกจาก `=` จึงรวมกติกา Guest/User ไว้ที่เดียวเพื่อ
/// ป้องกันแต่ละ repository เขียนเงื่อนไขไม่ตรงกัน
Expression<bool> ownedBy(TextColumn column, String? userId) =>
    userId == null ? column.isNull() : column.equals(userId);

/// ปฏิเสธความสัมพันธ์ Task/Event → Project ที่ข้าม owner
Future<void> ensureProjectOwned(
  AppDatabase db, {
  required String? projectId,
  required String? userId,
}) async {
  if (projectId == null) return;
  final query = db.select(db.projects)
    ..where(
      (project) =>
          project.id.equals(projectId) &
          ownedBy(project.userId, userId) &
          project.deletedAt.isNull(),
    );
  if (await query.getSingleOrNull() == null) {
    throw StateError('Project does not belong to the active owner.');
  }
}
