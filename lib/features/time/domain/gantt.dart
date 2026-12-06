import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/domain/task_grouping.dart';

/// ช่วงเวลาที่ไทม์ไลน์วาด — วันแรกกับจำนวนวัน
typedef GanttWindow = ({DateTime start, int dayCount});

/// ตำแหน่งของแถบบนไทม์ไลน์ นับเป็น "วัน" ไม่ใช่พิกเซล
///
/// ชั้น domain ไม่รู้ว่าหนึ่งวันกว้างกี่พิกเซล วิดเจ็ตเป็นคนคูณเอง
typedef GanttSpan = ({int offset, int days});

/// วันแรกและจำนวนวันของไทม์ไลน์
///
/// อย่างน้อยต้องครอบ -3 ถึง +14 วันจากวันนี้ เพื่อให้จอไม่โล่งตอนยังไม่มีข้อมูล
/// แล้วขยายออกตามวันที่ที่มีอยู่จริง และเผื่อขอบข้างละหนึ่งวันไม่ให้แถบไปชนขอบ
///
/// รับ "วันนี้" เป็นพารามิเตอร์ ห้ามอ่านนาฬิกาเอง — แอปถูกเปิดค้างข้ามคืนได้
GanttWindow ganttWindow({
  required List<Project> projects,
  required List<Task> tasks,
  required DateTime today,
}) {
  final current = dateOnly(today);
  var min = current.subtract(const Duration(days: 3));
  var max = current.add(const Duration(days: 14));

  void stretch(DateTime? date) {
    if (date == null) return;
    final day = dateOnly(date);
    if (day.isBefore(min)) min = day;
    if (day.isAfter(max)) max = day;
  }

  for (final project in projects) {
    stretch(project.startDate);
    stretch(project.endDate);
  }
  for (final task in tasks) {
    stretch(task.startDate);
    stretch(task.endDate);
  }

  min = min.subtract(const Duration(days: 1));
  max = max.add(const Duration(days: 1));

  return (start: min, dayCount: _daysBetween(min, max) + 1);
}

/// ตำแหน่งและความยาวของแถบ คืน `null` เมื่องานไม่มีวันที่ทั้งคู่
///
/// ข้างที่ขาดใช้ค่าอีกฝั่งแทน กติกาเดียวกับ `dateStatus`
/// แถบที่เริ่มก่อนขอบซ้ายของหน้าต่างถูกตัดให้เริ่มที่ศูนย์ ไม่ใช่ติดลบ
GanttSpan? ganttSpan(DateTime? start, DateTime? end, DateTime windowStart) {
  if (start == null && end == null) return null;

  final from = dateOnly(start ?? end!);
  final to = dateOnly(end ?? start!);
  final origin = dateOnly(windowStart);

  final offset = _daysBetween(origin, from);
  final endExclusive = _daysBetween(origin, to) + 1;
  final clamped = offset < 0 ? 0 : offset;

  // กันความยาวติดลบไม่ให้หลุดไปถึง Positioned(width:) ที่จะ assert ทันที
  // ตอนนี้ไปไม่ถึงเพราะ assertValidDateRange กันตอนบันทึกอยู่แล้ว แต่ตัวกติกา
  // ไม่ควรพึ่งว่าคนเรียกกรองมาให้ดีเสมอ
  final days = endExclusive - clamped;
  return (offset: clamped, days: days < 1 ? 1 : days);
}

/// แถวของไทม์ไลน์: โปรเจกต์ทุกใบ ตามด้วยกล่องเข้าท้ายสุดถ้ามีงานที่มีวันที่
///
/// ต่างจากการจัดกลุ่มใน Space สองอย่าง: งานที่ไม่มีวันที่ทั้งคู่ไม่ขึ้นเลย
/// เพราะวาดไม่ได้ และโปรเจกต์ยังขึ้นถึงจะไม่มีงาน เพราะตัวโปรเจกต์เองมีแถบ
List<TaskGroup> ganttGroups({
  required List<Project> projects,
  required List<Task> tasks,
}) {
  final dated = tasks.where((t) => t.startDate != null || t.endDate != null);

  final groups = <TaskGroup>[
    for (final project in projects)
      (
        project: project,
        tasks: dated.where((t) => t.projectId == project.id).toList(),
      ),
  ];

  final inbox = dated.where((t) => t.projectId == null).toList();
  if (inbox.isNotEmpty) groups.add((project: null, tasks: inbox));

  return groups;
}

int _daysBetween(DateTime from, DateTime to) => to.difference(from).inDays;

/// ฝั่งที่แถบหลุดออกไปนอกช่วงที่เห็นบนไทม์ไลน์
enum GanttSide {
  /// อยู่ก่อนขอบซ้ายของช่องมอง (อดีตกว่าที่เห็น)
  before,

  /// อยู่หลังขอบขวาของช่องมอง (อนาคตกว่าที่เห็น)
  after,
}

/// แถบอยู่นอกช่วงที่เห็นทั้งแถบไหม คืนฝั่งที่มันอยู่ หรือ `null` เมื่อยังเห็น
/// อย่างน้อยบางส่วน
///
/// [from] กับ [to] คือขอบซ้ายและขวาของช่องมอง นับเป็นวันจากขอบซ้ายของ
/// หน้าต่างแบบเดียวกับ `offset` ของ [GanttSpan] เป็นทศนิยมได้ เพราะเลื่อน
/// ค้างกลางวันได้ แถบที่จบพอดีขอบนับว่าอยู่นอกจอ เพราะไม่เหลืออะไรให้เห็น
GanttSide? ganttOffscreen(
  GanttSpan span, {
  required double from,
  required double to,
}) {
  if (span.offset + span.days <= from) return GanttSide.before;
  if (span.offset >= to) return GanttSide.after;
  return null;
}

/// ขอบซ้ายของช่องมอง (นับเป็นวัน) ที่ควรเลื่อนไปเมื่อแตะชิปของแถบที่อยู่นอกจอ
///
/// แถบที่สั้นพอวางในช่องมองได้พร้อม [margin] สองข้างอยู่กลางจอ แถบที่ยาวกว่า
/// ช่องมองโผล่ฝั่งที่ใกล้ช่องมองเดิม ([side] คือฝั่งที่แถบอยู่) จะได้ไม่กระโดด
/// ข้ามทั้งแถบไปอีกปลาย คนเรียกต้องตัดผลให้อยู่ในช่วงที่เลื่อนได้เอง
double ganttRevealStart(
  GanttSpan span, {
  required double visibleDays,
  required GanttSide side,
  double margin = 0.5,
}) {
  if (span.days + margin * 2 <= visibleDays) {
    return span.offset + span.days / 2 - visibleDays / 2;
  }
  return switch (side) {
    GanttSide.after => span.offset - margin,
    GanttSide.before => span.offset + span.days + margin - visibleDays,
  };
}
