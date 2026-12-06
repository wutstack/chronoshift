import 'package:chronoshifts/core/domain/day_time.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';

/// เวลาที่ซิงก์สำเร็จครั้งล่าสุดสำหรับต่อท้าย "ซิงก์ล่าสุด"
///
/// วันที่บนจอเป็น พ.ศ. ทุกที่ในแอป และประกอบผ่าน helper กลางเท่านั้น
String lastSyncText(DateTime? lastSuccessAt) {
  final last = lastSuccessAt?.toLocal();
  if (last == null) return 'ยังไม่เคย';
  final clock = formatDayTime(Duration(hours: last.hour, minutes: last.minute));
  return '${thaiFullDate(last)} $clock';
}
