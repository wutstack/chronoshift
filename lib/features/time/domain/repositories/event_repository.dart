import 'package:chronoshifts/features/time/domain/entities/event.dart';

/// สัญญาของชั้นข้อมูลสำหรับนัดหมาย
abstract interface class EventRepository {
  /// นัดของวันหนึ่ง เรียงตามเวลาเริ่ม
  ///
  /// อ่านทีละวันไม่ใช่ยกทั้งตารางเหมือนงาน เพราะไม่มีจอไหนต้องเห็นนัดทุกวัน
  /// พร้อมกัน — มุมมองวันเห็นวันเดียว และการตรวจนัดชนใน ticket 09 ก็เทียบ
  /// เฉพาะนัดในวันเดียวกัน ปีหนึ่งมีนัดเป็นพันรายการ แต่ที่ต้องส่งมาคือหลักสิบ
  Stream<List<Event>> watchByDate(DateTime date);

  /// สร้างนัดใหม่ คืนตัวที่สร้างพร้อม id และเวลาที่ตั้งให้แล้ว
  Future<Event> create({
    required String title,
    required DateTime date,
    required Duration start,
    required Duration end,
    required EventKind kind,
    String? projectId,
    String meetingLink,
    int travelMinutes,
  });

  /// บันทึกการแก้ไข (อัปเดต `updatedAt` ให้เอง)
  Future<void> update(Event event);

  Future<void> delete(String id);
}
