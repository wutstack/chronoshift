import 'package:flutter_bloc/flutter_bloc.dart';

/// สิ่งที่ Space กรองอยู่ — `null` คือ "ทั้งหมด", `inboxFilterId` คือกล่องเข้า
/// นอกนั้นคือ id โปรเจกต์
///
/// อยู่ระดับ shell เป็น lazy singleton เพราะ Lens อื่นต้องสั่งได้ด้วย:
/// ticket 07 ให้ผู้ใช้แตะชื่อโปรเจกต์บนไทม์ไลน์แล้วกระโดดมา Space ที่กรองไว้ให้
/// ถ้าเป็น state ของหน้า Space เอง Lens อื่นจะเอื้อมมาไม่ถึง
class ProjectFilterCubit extends Cubit<String?> {
  ProjectFilterCubit() : super(null);

  void selectAll() => emit(null);

  void select(String projectId) => emit(projectId);

  /// เรียกหลังลบโปรเจกต์ที่กำลังกรองอยู่ ไม่งั้นจอจะว่างโดยไม่มีเหตุผล
  void clearIfSelected(String projectId) {
    if (state == projectId) emit(null);
  }
}
