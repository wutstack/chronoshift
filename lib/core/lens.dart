import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:flutter/material.dart';

/// คำบรรยายของไทม์ไลน์ — TimeView.gantt ใช้ตัวเดียวกันนี้ เพราะไทม์ไลน์คือ
/// มุมมองตั้งต้นของ Lens Time ปล่อยให้เป็นสองสตริงแล้วมันจะเพี้ยนออกจากกัน
const timelineSubtitle = 'ภาพรวมทั้งโครงการ';

/// มุมมองหนึ่งของชุดข้อมูลเดียวกัน สลับได้จากแถบล่าง
///
/// ลำดับของค่าในนี้คือลำดับของสาขาใน `StatefulShellRoute` และลำดับปุ่ม
/// ในแถบล่าง — เปลี่ยนลำดับที่นี่ที่เดียวแล้วทั้งสองที่ตามกันเอง
enum Lens {
  // หัวจอของ Today ใช้วันที่ของวันนี้แทน [title] และคำทักทายแทน [subtitle]
  // สองค่านี้จึงเป็นแค่ชื่อเรียก ดู `_Header` ใน `app_shell.dart`
  today(
    path: '/today',
    label: 'Today',
    title: 'Today',
    subtitle: 'วันนี้มีอะไรบ้าง',
    accent: todayAccent,
    icon: Icons.wb_sunny_outlined,
  ),
  space(
    path: '/space',
    label: 'Space',
    title: 'งานของฉัน',
    subtitle: 'จัดกลุ่มตามโปรเจกต์',
    accent: spaceAccent,
    icon: Icons.task_alt_rounded,
  ),
  time(
    path: '/time',
    label: 'Time',
    title: 'ตารางเวลา',
    subtitle: timelineSubtitle,
    accent: timeAccent,
    icon: Icons.calendar_month_outlined,
  ),
  sub(
    path: '/sub',
    label: 'Sub',
    title: 'ซับสคริปชัน',
    subtitle: 'บริการที่สมัครไว้',
    accent: subAccent,
    icon: Icons.credit_card_rounded,
  );

  const Lens({
    required this.path,
    required this.label,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.icon,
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

  /// ไอคอนบนแถบล่าง คู่กับ [label] เสมอ ไม่ใช้แทนคำ
  final IconData icon;
}
