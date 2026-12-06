import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/domain/task_grouping.dart';

/// งานที่โผล่ในมุมมองวัน พร้อมป้ายว่าวันนั้นเป็นวันครบกำหนดหรือยัง
typedef DayTask = ({Task task, bool due});

extension DayTaskX on DayTask {
  /// คำบนป้ายของงาน — วันสุดท้ายของช่วงคือ "ครบกำหนด" ที่เหลือคือ "ช่วงทำงาน"
  String get label => due ? 'ครบกำหนด' : 'ช่วงทำงาน';
}

/// งานที่ช่วงวันที่คร่อมวันที่ที่เลือกอยู่ เรียงตามลำดับที่ควรลงมือ
///
/// - งานที่ติ๊กเสร็จแล้วไม่ขึ้น มุมมองนี้ตอบคำถาม "วันนี้ต้องทำอะไร" ไม่ใช่
///   "วันนี้เกิดอะไรขึ้น" ของที่ปิดไปแล้วจึงไม่ใช่คำตอบ
/// - งานที่มีวันที่ข้างเดียวใช้ข้างที่มีแทนอีกข้าง กติกาเดียวกับ `dateStatus`
///   งานที่ไม่มีวันที่เลยไม่ขึ้น เพราะมันไม่ได้อยู่บนปฏิทินวันไหน
///
/// รับวันที่เป็นพารามิเตอร์ ห้ามอ่านนาฬิกาเอง — ผู้ใช้เลื่อนไปดูวันอื่นได้
List<DayTask> tasksOnDate({
  required List<Task> tasks,
  required DateTime date,
}) {
  final day = dateOnly(date);

  final matched = tasks.where((task) {
    if (task.done) return false;
    if (task.startDate == null && task.endDate == null) return false;

    final start = dateOnly(task.startDate ?? task.endDate!);
    final end = dateOnly(task.endDate ?? task.startDate!);
    return !day.isBefore(start) && !day.isAfter(end);
  });

  return [
    for (final task in sortTasks(matched))
      (task: task, due: dueDateOf(task) == day),
  ];
}

/// วันครบกำหนดของงาน (ตัดเวลาออกแล้ว) — วันจบ หรือวันเริ่มถ้าไม่มีวันจบ
/// `null` เมื่องานไม่มีวันที่เลย
///
/// งานที่มีแค่วันเริ่มเป็นงานวันเดียว (กติกาเดียวกับ `dateStatus`) วันนั้นจึง
/// เป็นวันครบกำหนดด้วย มุมมองวันนี้ขึ้นป้าย "ครบกำหนด" และปฏิทินทำเครื่องหมาย
/// งานที่วันเดียวกัน
DateTime? dueDateOf(Task task) {
  final due = task.endDate ?? task.startDate;
  return due == null ? null : dateOnly(due);
}
