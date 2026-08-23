import 'package:chronoshifts/core/theme/app_palette.dart';

/// คำบรรยายของไทม์ไลน์ — TimeView.gantt ใช้ตัวเดียวกันนี้ เพราะไทม์ไลน์คือ
/// มุมมองตั้งต้นของ Lens Time ปล่อยให้เป็นสองสตริงแล้วมันจะเพี้ยนออกจากกัน
const timelineSubtitle = 'ภาพรวมทั้งโครงการ';

/// มุมมองหนึ่งของชุดข้อมูลเดียวกัน สลับได้จากแถบล่าง
///
/// ลำดับของค่าในนี้คือลำดับของสาขาใน `StatefulShellRoute` และลำดับปุ่ม
/// ในแถบล่าง — เปลี่ยนลำดับที่นี่ที่เดียวแล้วทั้งสองที่ตามกันเอง
enum Lens {
  space(
    path: '/space',
    label: 'Space',
    title: 'งานของฉัน',
    subtitle: 'จัดกลุ่มตามโปรเจกต์',
    accent: spaceAccent,
  ),
  time(
    path: '/time',
    label: 'Time',
    title: 'ตารางเวลา',
    subtitle: timelineSubtitle,
    accent: timeAccent,
  ),
  sub(
    path: '/sub',
    label: 'Sub',
    title: 'ซับสคริปชัน',
    subtitle: 'บริการที่สมัครไว้',
    accent: subAccent,
  );

  const Lens({
    required this.path,
    required this.label,
    required this.title,
    required this.subtitle,
    required this.accent,
  });

  /// เส้นทางของสาขานี้
  final String path;

  /// ชื่อบนแถบล่างและป้ายบอก Lens
  final String label;

  /// หัวข้อบนหัวจอ
  final String title;

  /// คำบรรยายใต้หัวข้อ
  final String subtitle;

  /// สีประจำ Lens
  final PaletteColor accent;
}
