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
    Color? light,
  }) : deep = deep ?? hex,
       light = light ?? hex;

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

  /// เฉดสว่างสำหรับตัวอักษรบนพื้นอ่อนของธีมมืด ถ้าไม่ได้ระบุจะใช้ [hex]
  final Color light;
}

// ── accent ของ Lens  ────────────────────────────────────────
/// Today ไม่มีข้อมูลของตัวเอง จึงไม่มีสีข้อมูลประจำ Lens (ADR-0008)
///
/// เป็นสีกลางของหมึก ให้แถบล่างหยิบพื้นอ่อนกับตัวอักษรผ่าน `AppTokens` ได้
/// ทางเดียวกับ Lens อื่น ส่วนปุ่ม + ของ Today ใช้พื้นทึบ `solid` ของธีมแทน
const todayAccent = PaletteColor(
  id: 'today',
  name: 'Today',
  hex: Color(0xFF8A867C),
  soft: Color(0xFFEFEDE7),
  deep: Color(0xFF23211C),
  light: Color(0xFFF2EFE8),
);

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
  // สีเทาหลักจางเกินบนพื้นอ่อนนี้ แท็บ/ตัวเลือกที่ถูกเลือกจะอ่านยากกว่าตอนไม่เลือก
  deep: Color(0xFF5F5D56),
);

const projectColors = <PaletteColor>[
  PaletteColor(
    id: 'green',
    name: 'เขียว',
    hex: Color(0xFF34A878),
    soft: Color(0xFFE6F4EC),
    deep: Color(0xFF1E7A54),
    light: Color(0xFF4FC497),
  ),
  PaletteColor(
    id: 'purple',
    name: 'ม่วง',
    hex: Color(0xFF8E7BE8),
    soft: Color(0xFFECE8FB),
    deep: Color(0xFF5B46C7),
    light: Color(0xFFA696F2),
  ),
  PaletteColor(
    id: 'orange',
    name: 'ส้ม',
    hex: Color(0xFFEE8A57),
    soft: Color(0xFFFBEBDF),
    deep: Color(0xFFA9501F),
  ),
  PaletteColor(
    id: 'emerald',
    name: 'เขียวมรกต',
    hex: Color(0xFF2BB0A4),
    soft: Color(0xFFDFF3F1),
    deep: Color(0xFF11766C),
    light: Color(0xFF3CC4B7),
  ),
  PaletteColor(
    id: 'pink',
    name: 'ชมพู',
    hex: Color(0xFFE883A8),
    soft: Color(0xFFFBE8F0),
    deep: Color(0xFFB0386A),
  ),
  PaletteColor(
    id: 'amber',
    name: 'อำพัน',
    hex: Color(0xFFDDA63C),
    soft: Color(0xFFF7EFD8),
    deep: Color(0xFF86600F),
  ),
];

// ── สีที่ผู้ใช้เลือกเอง ─────────────────────────────────────────
//
// ตัวเลือกสีให้ปรับแค่เฉดกับความเข้ม ความอิ่มตัวคงที่ และความสว่างอยู่ในช่วงของ
// จานสีด้านบน ผู้ใช้จึงเลือกสีขาวหรือดำที่จุดสีกลืนไปกับการ์ดไม่ได้
const _customSaturation = 0.7;
const _customLightest = 0.7;
const _customDeepest = 0.36;

/// พื้นการ์ดที่ใช้เทียบ contrast ของเฉดตัวอักษร ค่าเดียวกับ `surface` ของสองธีม
/// ใน `app_theme.dart` เพราะ `paletteColorOf` ไม่มี context ให้อ่านธีม
const _darkSurfaceForContrast = Color(0xFF221F1A);
const _lightSurfaceForContrast = Color(0xFFFFFFFF);

/// contrast ขั้นต่ำของตัวอักษรขนาดปกติตาม WCAG AA
const minTextContrast = 4.5;

final _customColorPattern = RegExp(r'^#[0-9a-fA-F]{6}$');

/// ค่าใน `projects.color` เป็นสีที่เลือกเองในรูปแบบ `#RRGGBB` ไหม
bool isCustomColor(String value) => _customColorPattern.hasMatch(value);

/// แปลงค่าจากตัวเลือกสีเป็นสี [hue] 0–360, [tone] 0 (อ่อนสุด) – 1 (เข้มสุด)
Color customColorFrom({required double hue, required double tone}) {
  final lightness = _customLightest + (_customDeepest - _customLightest) * tone;
  return HSLColor.fromAHSL(1, hue, _customSaturation, lightness).toColor();
}

/// ตำแหน่งบนตัวเลือกสีของสีหนึ่ง สีเก่าที่อยู่นอกช่วงจะได้ตำแหน่งที่ใกล้ที่สุด
({double hue, double tone}) customSlidersOf(Color color) {
  final hsl = HSLColor.fromColor(color);
  final tone =
      (_customLightest - hsl.lightness) / (_customLightest - _customDeepest);
  return (hue: hsl.hue, tone: tone.clamp(0, 1).toDouble());
}

/// รูปแบบที่เก็บลงฐานข้อมูล
String colorToHex(Color color) {
  final rgb = color.toARGB32() & 0xFFFFFF;
  return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

/// ชื่อเรียกเฉดสี ให้ screen reader อ่านแทนตัวเลของศา
String hueName(double hue) => switch (hue) {
  < 15 => 'แดง',
  < 45 => 'ส้ม',
  < 70 => 'เหลือง',
  < 165 => 'เขียว',
  < 195 => 'เขียวอมฟ้า',
  < 250 => 'น้ำเงิน',
  < 290 => 'ม่วง',
  < 345 => 'ชมพู',
  _ => 'แดง',
};

/// สร้างชุดสีจากสีที่ผู้ใช้เลือก พร้อมเฉดตัวอักษรที่อ่านออกบนพื้นอ่อนของตัวเอง
///
/// ธีมสว่างใช้ [PaletteColor.deep] ธีมมืดใช้ [PaletteColor.light] ถ้าใช้ [hex]
/// ตรง ๆ แบบจานสีสำเร็จรูป สีอ่อนจะจางบนพื้นขาว และสีเข้มจะหายบนพื้นมืด
PaletteColor customPaletteColor(String id, Color hex) => PaletteColor(
  id: id,
  name: 'กำหนดเอง',
  hex: hex,
  soft: hex.withValues(alpha: 0.13),
  deep: readableOn(
    Color.alphaBlend(hex.withValues(alpha: 0.13), _lightSurfaceForContrast),
    hex,
    step: -0.02,
  ),
  light: readableOn(
    Color.alphaBlend(hex.withValues(alpha: 0.14), _darkSurfaceForContrast),
    hex,
    step: 0.02,
  ),
);

/// ไล่ความสว่างของ [ink] ทีละ [step] จนอ่านออกบน [background]
Color readableOn(Color background, Color ink, {required double step}) {
  var hsl = HSLColor.fromColor(ink);
  while (contrastRatio(hsl.toColor(), background) < minTextContrast) {
    final next = hsl.lightness + step;
    if (next < 0 || next > 1) break;
    hsl = hsl.withLightness(next);
  }
  return hsl.toColor();
}

double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return ((la > lb ? la : lb) + 0.05) / ((la > lb ? lb : la) + 0.05);
}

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
