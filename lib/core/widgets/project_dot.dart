import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:flutter/material.dart';

/// จุดสีประจำโปรเจกต์
class ProjectDot extends StatelessWidget {
  const ProjectDot({
    required this.color,
    this.size = 9,
    this.ring = false,
    super.key,
  });

  final PaletteColor color;
  final double size;

  /// วงสีอ่อนรอบจุด ใช้ที่หัวกลุ่มใน Space
  final bool ring;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.hex,
        boxShadow: ring
            ? [BoxShadow(color: color.soft, spreadRadius: 3)]
            : null,
      ),
    );
  }
}

/// แปลงค่า `color` ที่เก็บในฐานข้อมูลเป็นสีที่ใช้วาดจริง
///
/// รับได้สองแบบ: id ของสีจากจานสี (`purple`) หรือสีที่ผู้ใช้เลือกเอง
/// (`#RRGGBB`) ค่าที่อ่านไม่ออกให้ตกไปเป็นสีของกล่องเข้า
PaletteColor paletteColorOf(String? value) {
  if (value == null) return inboxColor;

  if (value.startsWith('#')) {
    final parsed = int.tryParse(value.substring(1), radix: 16);
    if (parsed == null || value.length != 7) return inboxColor;
    final hex = Color(0xFF000000 | parsed);
    return PaletteColor(
      id: value,
      name: 'กำหนดเอง',
      hex: hex,
      soft: hex.withValues(alpha: 0.13),
    );
  }

  for (final color in projectColors) {
    if (color.id == value) return color;
  }
  return inboxColor;
}
