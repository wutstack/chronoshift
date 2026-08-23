import 'package:chronoshifts/core/domain/date_status.dart';

/// ข้อความ UI ที่ใช้ร่วมกันในแอป — รวมไว้จุดเดียวเพื่อแปลงเป็น ARB ได้ภายหลัง
abstract final class AppStrings {
  static String dateStatus(DateStatus status) => switch (status) {
    DateStatus.active => 'กำลังทำ',
    DateStatus.overdue => 'เลยกำหนด',
    DateStatus.future => 'อนาคต',
    DateStatus.none => 'ไม่มีวันที่',
  };
}
