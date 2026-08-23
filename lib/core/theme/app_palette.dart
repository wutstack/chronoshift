import 'package:flutter/widgets.dart';

/// สีของ "ข้อมูล" ไม่ใช่สีของธีม — โปรเจกต์สีม่วงก็ม่วงทั้งสองธีม จึงไม่ได้
/// อยู่ใน ThemeData แต่ก็ห้ามกระจายไปตามวิดเจ็ต เก็บไว้ที่ไฟล์นี้ที่เดียว
///
/// การเลือกว่าจะใช้เฉดไหนในธีมไหนเป็นหน้าที่ของ `AppTokens` ไม่ใช่ของวิดเจ็ต
@immutable
class PaletteColor {
  const PaletteColor({
    required this.id,
    required this.name,
    required this.hex,
    required this.soft,
    Color? deep,
  }) : deep = deep ?? hex;

  /// id ที่เก็บลงฐานข้อมูล
  final String id;

  /// ชื่อที่ผู้ใช้เห็น
  final String name;

  /// สีหลัก
  final Color hex;

  /// พื้นอ่อนสำหรับธีมสว่าง
  final Color soft;

  /// เฉดเข้มสำหรับตัวอักษรบนพื้นอ่อน ถ้าไม่ได้ระบุจะใช้ [hex]
  final Color deep;
}

// ── accent ของสาม Lens ────────────────────────────────────────
const spaceAccent = PaletteColor(
  id: 'space',
  name: 'Space',
  hex: Color(0xFF2A9D6F),
  soft: Color(0xFFE6F4EC),
  deep: Color(0xFF1E7A54),
);

const timeAccent = PaletteColor(
  id: 'time',
  name: 'Time',
  hex: Color(0xFF4574E0),
  soft: Color(0xFFE9EFFC),
  deep: Color(0xFF2F57BC),
);

const subAccent = PaletteColor(
  id: 'sub',
  name: 'Sub',
  hex: Color(0xFF7B61E0),
  soft: Color(0xFFEDEAFC),
  deep: Color(0xFF4F3DBB),
);

// ── สีของโปรเจกต์ ─────────────────────────────────────────────
const inboxColor = PaletteColor(
  id: 'inbox',
  name: 'กล่องเข้า',
  hex: Color(0xFF9C9A92),
  soft: Color(0xFFEFEDE8),
);

const projectColors = <PaletteColor>[
  PaletteColor(
    id: 'green',
    name: 'เขียว',
    hex: Color(0xFF34A878),
    soft: Color(0xFFE6F4EC),
  ),
  PaletteColor(
    id: 'purple',
    name: 'ม่วง',
    hex: Color(0xFF8E7BE8),
    soft: Color(0xFFECE8FB),
  ),
  PaletteColor(
    id: 'orange',
    name: 'ส้ม',
    hex: Color(0xFFEE8A57),
    soft: Color(0xFFFBEBDF),
  ),
  PaletteColor(
    id: 'emerald',
    name: 'เขียวมรกต',
    hex: Color(0xFF2BB0A4),
    soft: Color(0xFFDFF3F1),
  ),
  PaletteColor(
    id: 'pink',
    name: 'ชมพู',
    hex: Color(0xFFE883A8),
    soft: Color(0xFFFBE8F0),
  ),
  PaletteColor(
    id: 'amber',
    name: 'อำพัน',
    hex: Color(0xFFDDA63C),
    soft: Color(0xFFF7EFD8),
  ),
];

// ── หมวดหมู่ของ Subscription ──────────────────────────────────
const subCategories = <PaletteColor>[
  PaletteColor(
    id: 'entertain',
    name: 'บันเทิง',
    hex: Color(0xFFE883A8),
    soft: Color(0xFFFBE8F0),
  ),
  PaletteColor(
    id: 'music',
    name: 'เพลง',
    hex: Color(0xFF34A878),
    soft: Color(0xFFE6F4EC),
  ),
  PaletteColor(
    id: 'work',
    name: 'ทำงาน',
    hex: Color(0xFF4574E0),
    soft: Color(0xFFE9EFFC),
  ),
  PaletteColor(
    id: 'cloud',
    name: 'คลาวด์/จัดเก็บ',
    hex: Color(0xFF2BB0A4),
    soft: Color(0xFFDFF3F1),
  ),
  PaletteColor(
    id: 'fitness',
    name: 'สุขภาพ/ฟิตเนส',
    hex: Color(0xFFEE8A57),
    soft: Color(0xFFFBEBDF),
  ),
  PaletteColor(
    id: 'learn',
    name: 'เรียนรู้',
    hex: Color(0xFF8E7BE8),
    soft: Color(0xFFECE8FB),
  ),
  PaletteColor(
    id: 'other',
    name: 'อื่น ๆ',
    hex: Color(0xFF9C9A92),
    soft: Color(0xFFEFEDE8),
  ),
];
