import 'package:flutter/material.dart';

/// ไอคอนตัวใหญ่จาง ๆ เป็นพื้นหลังของกล่องบน Today — ขนาดและความจางเดียวกัน
/// ทุกกล่อง (เจ้าของงานติว่าไอคอนแต่ละกล่องไม่เท่ากัน 2026-12-06)
///
/// กล่อง bento วางใน `Stack` ผ่าน [TodayWatermark.corner] ซึ่งล้นมุมขวาล่าง
/// กล่องต้องตัดขอบมน (`Material.clipBehavior`) ส่วนที่ล้นจะได้หายไปตามมุม
/// การ์ดนัดถัดไปวางทั้งตัวชิดขวากลางก้อนข้อความ ไม่ล้น (ล้นแล้วไอคอนกล้อง
/// เหลือแค่สี่เหลี่ยม ดูไม่สมดุล — เจ้าของงานติ 2026-12-06) ไม่รับแตะ และ
/// กล่องห่อ semantics ของตัวเองอยู่แล้ว
class TodayWatermark extends StatelessWidget {
  const TodayWatermark({required this.icon, required this.ink, super.key});

  final IconData icon;

  /// สีตัวอักษรหลักของกล่อง ไอคอนใช้สีนี้จาง [opacity]
  final Color ink;

  /// เท่ากันทุกกล่อง กล่องครึ่งความสูงของ bento (~100) วางแล้วส่วนที่เห็นยัง
  /// อยู่ใต้ลูกศรมุมขวาบน
  static const size = 76.0;

  /// ระยะที่ล้นออกนอกขอบกล่อง
  static const bleed = 16.0;

  static const opacity = 0.08;

  /// มุมขวาล่างของกล่อง bento
  static Widget corner({required IconData icon, required Color ink}) =>
      Positioned(
        right: -bleed,
        bottom: -bleed,
        child: TodayWatermark(icon: icon, ink: ink),
      );

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Icon(
          icon,
          size: size,
          color: ink.withValues(alpha: opacity),
        ),
      ),
    );
  }
}
