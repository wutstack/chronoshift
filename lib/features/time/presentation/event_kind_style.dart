import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:flutter/material.dart';

/// หน้าตาของประเภทนัดบนจอ
///
/// อยู่แยกจากทั้งฟอร์มและรายการวัน เพราะทั้งสองที่ต้องใช้ไอคอนตัวเดียวกัน —
/// ถ้าปล่อยให้ตัวหนึ่ง import อีกตัว รายการวันจะกลายเป็นว่าต้องรู้จักฟอร์ม
/// ทั้งที่มันแค่วาดไอคอน ส่วนคำอ่าน (`label`) อยู่บน enum ในชั้น domain
extension EventKindStyle on EventKind {
  IconData get icon => switch (this) {
    EventKind.online => Icons.videocam_outlined,
    EventKind.onsite => Icons.place_outlined,
  };
}
