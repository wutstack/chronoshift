import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';

/// กลุ่มหนึ่งกลุ่มในรายการ — กล่องเข้าคือกลุ่มที่ไม่มีโปรเจกต์
typedef TaskGroup = ({Project? project, List<Task> tasks});

extension TaskGroupX on TaskGroup {
  /// ชื่อเรียกกลุ่มที่คงที่ข้ามการวาดจอ ใช้จำว่าแถบ "เสร็จแล้ว" ของกลุ่มไหน
  /// ถูกกางไว้ — กล่องเข้าไม่มี id ของตัวเองจึงต้องมีชื่อสำรองให้
  String get key => project?.id ?? 'inbox';

  /// งานที่ยังต้องทำ — ตัวที่อยู่ในรายการหลัก
  List<Task> get undone => sortTasks(tasks.where((t) => !t.done));

  /// งานที่เสร็จแล้ว — ตัวที่ถูกยุบไว้ใต้แถบ "เสร็จแล้ว N รายการ"
  List<Task> get done => sortTasks(tasks.where((t) => t.done));
}

/// เรียงงานตามลำดับที่ควรลงมือจริง โดยไม่เปลี่ยนรายการต้นฉบับ
List<Task> sortTasks(Iterable<Task> tasks) {
  final sorted = tasks.toList()
    ..sort((a, b) {
      if (a.done != b.done) return a.done ? 1 : -1;

      // ข้างที่ขาดใช้ค่าอีกฝั่งแทน กติกาเดียวกับ dateStatus()
      final aStart = a.startDate ?? a.endDate;
      final bStart = b.startDate ?? b.endDate;
      if (aStart == null && bStart != null) return 1;
      if (aStart != null && bStart == null) return -1;
      if (aStart == null && bStart == null) return 0;
      return aStart!.compareTo(bStart!);
    });
  return sorted;
}

/// จัดงานเข้ากลุ่มตามกติกาของดีไซน์
///
/// - กล่องเข้าปักบนสุด และโผล่เฉพาะตอนมีงานอยู่จริง
/// - โปรเจกต์ที่ไม่มีงานถูกซ่อนในมุมมอง "ทั้งหมด" ไม่งั้นรายการจะเต็มไปด้วย
///   หัวข้อว่าง ๆ แต่ถ้ากรองโปรเจกต์นั้นอยู่ต้องเห็น เพราะไม่งั้นจอจะว่างเปล่า
///   จนผู้ใช้นึกว่าตัวกรองพัง
List<TaskGroup> groupTasks({
  required List<Project> projects,
  required List<Task> tasks,
  required String? filterId,
}) {
  final groups = <TaskGroup>[];

  if (filterId == null) {
    final inbox = tasks.where((t) => t.projectId == null).toList();
    if (inbox.isNotEmpty) groups.add((project: null, tasks: inbox));
  }

  for (final project in projects) {
    if (filterId != null && filterId != project.id) continue;
    final list = tasks.where((t) => t.projectId == project.id).toList();
    if (list.isNotEmpty || filterId == project.id) {
      groups.add((project: project, tasks: list));
    }
  }

  return groups;
}
