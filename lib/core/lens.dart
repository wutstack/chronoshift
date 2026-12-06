import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:flutter/material.dart';

/// มุมมองหนึ่งของชุดข้อมูลเดียวกัน สลับได้จากแถบล่าง
///
/// ลำดับของค่าในนี้คือลำดับของสาขาใน `StatefulShellRoute` และลำดับปุ่ม
/// ในแถบล่าง — เปลี่ยนลำดับที่นี่ที่เดียวแล้วทั้งสองที่ตามกันเอง
enum Lens {
  // หัวข้อของ Today เป็นคำทักทายในหน้าเอง ไม่ได้ใช้ [title] ดู `TodayHeading`
  today(
    path: '/today',
    label: 'Today',
    title: 'Today',
    accent: todayAccent,
    icon: Icons.wb_sunny_outlined,
  ),
  space(
    path: '/space',
    label: 'Space',
    title: 'งานของฉัน',
    accent: spaceAccent,
    icon: Icons.task_alt_rounded,
  ),
  // หัวข้อของ Time อยู่ในหน้าเองใต้ตัวสลับ (วันที่ที่เลือก หรือ "ไทม์ไลน์")
  // ไม่ได้ใช้ [title] ดู `DayHeading` และ `TimelineHeading`
  time(
    path: '/time',
    label: 'Time',
    title: 'ตารางเวลา',
    accent: timeAccent,
    icon: Icons.calendar_month_outlined,
  ),
  sub(
    path: '/sub',
    label: 'Sub',
    title: 'ซับสคริปชัน',
    accent: subAccent,
    icon: Icons.credit_card_rounded,
  );

  const Lens({
    required this.path,
    required this.label,
    required this.title,
    required this.accent,
    required this.icon,
  });

  /// เส้นทางของสาขานี้
  final String path;

  /// ชื่อบนแถบล่างและป้ายบอก Lens
  final String label;

  /// หัวข้อบนหัวจอ
  final String title;

  /// สีประจำ Lens
  final PaletteColor accent;

  /// ไอคอนบนแถบล่าง คู่กับ [label] เสมอ ไม่ใช้แทนคำ
  final IconData icon;
}
