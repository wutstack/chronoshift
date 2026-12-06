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

// ── accent ของ Lens (Pop Bento, ADR-0009) ──────────────────────
//
// [PaletteColor.hex] เป็นพื้นทึบคู่ตัวอักษรเกือบดำ (`AppTokens.inkOnAccent`)
// ได้ทั้งสองธีม และเป็นตัวอักษรบนพื้นมืดได้ตรง ๆ ส่วนตัวอักษรบนพื้นสว่างใช้
// [PaletteColor.deep]

/// Today ไม่มีข้อมูลของตัวเอง สีเหลืองนี้ใช้กับแถบล่างและป้ายเท่านั้น
/// ไม่ใช่สีข้อมูล (ADR-0009 แทนส่วนนี้ของ ADR-0008)
const todayAccent = PaletteColor(
  id: 'today',
  name: 'Today',
  hex: Color(0xFFFFD84D),
  soft: Color(0xFFFFF3C4),
  deep: Color(0xFF7A5A00),
);

const spaceAccent = PaletteColor(
  id: 'space',
  name: 'Space',
  hex: Color(0xFFC5F04A),
  soft: Color(0xFFEEF8CF),
  deep: Color(0xFF4A6B00),
);

const timeAccent = PaletteColor(
  id: 'time',
  name: 'Time',
  hex: Color(0xFF8C9BFF),
  soft: Color(0xFFE6E9FF),
  deep: Color(0xFF3A48C9),
  light: Color(0xFFA9B4FF),
);

const subAccent = PaletteColor(
  id: 'sub',
  name: 'Sub',
  hex: Color(0xFFFF7AC2),
  soft: Color(0xFFFFE3F2),
  deep: Color(0xFFB8186A),
  light: Color(0xFFFF9BD0),
);

/// สีของชิ้นพลุกระดาษตอนเคลียร์งานวันนี้ครบ: สีของ Space, Time, Sub, Today
/// และเขียวมรกต วนตามลำดับนี้ (artboard "Motion · กดเล่นได้")
final confettiColors = List<Color>.unmodifiable([
  spaceAccent.hex,
  timeAccent.hex,
  subAccent.hex,
  todayAccent.hex,
  const Color(0xFF5FD6C8),
]);

// ── สีของโปรเจกต์ ─────────────────────────────────────────────
const inboxColor = PaletteColor(
  id: 'inbox',
  name: 'กล่องเข้า',
  hex: Color(0xFF8F8DA0),
  soft: Color(0xFFECEAF3),
  // สีเทาหลักจางเกินบนพื้นอ่อนนี้ แท็บ/ตัวเลือกที่ถูกเลือกจะอ่านยากกว่าตอนไม่เลือก
  deep: Color(0xFF55536A),
  light: Color(0xFFB3B1C2),
);

/// id เก็บลงฐานข้อมูล เปลี่ยนแค่สี โปรเจกต์เดิมจึงเปลี่ยนสีตามโดยไม่แก้ข้อมูล
const projectColors = <PaletteColor>[
  PaletteColor(
    id: 'green',
    name: 'เขียว',
    hex: Color(0xFFC5F04A),
    soft: Color(0xFFEEF8CF),
    deep: Color(0xFF4A6B00),
  ),
  PaletteColor(
    id: 'purple',
    name: 'ม่วง',
    hex: Color(0xFFB69CFF),
    soft: Color(0xFFEFE9FF),
    deep: Color(0xFF5B3FD0),
  ),
  PaletteColor(
    id: 'orange',
    name: 'ส้ม',
    hex: Color(0xFFFF9F5A),
    soft: Color(0xFFFFEBDD),
    deep: Color(0xFFA34A0F),
  ),
  PaletteColor(
    id: 'emerald',
    name: 'เขียวมรกต',
    hex: Color(0xFF5FD6C8),
    soft: Color(0xFFDDF6F2),
    deep: Color(0xFF0B6E62),
  ),
  PaletteColor(
    id: 'pink',
    name: 'ชมพู',
    hex: Color(0xFFFF7AC2),
    soft: Color(0xFFFFE3F2),
    deep: Color(0xFFB8186A),
    light: Color(0xFFFF9BD0),
  ),
  PaletteColor(
    id: 'amber',
    name: 'อำพัน',
    hex: Color(0xFFFFD84D),
    soft: Color(0xFFFFF3C4),
    deep: Color(0xFF7A5A00),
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
const _darkSurfaceForContrast = Color(0xFF17171F);
const _lightSurfaceForContrast = Color(0xFFFFFFFF);

/// contrast ขั้นต่ำของตัวอักษรขนาดปกติตาม WCAG AA
const minTextContrast = 4.5;

/// contrast ขั้นต่ำของเส้นขอบและเครื่องหมายที่สื่อความหมายตาม WCAG AA
const minMarkContrast = 3.0;

/// contrast ขั้นต่ำของตัวอักษรใหญ่ตาม WCAG AA เท่ากับของเครื่องหมาย
const minLargeTextContrast = 3.0;

/// ตัวอักษรหนาตั้งแต่ขนาดนี้นับเป็นตัวอักษรใหญ่ตาม WCAG (14pt = 18.67px)
const double minLargeBoldTextSize = 14 * 4 / 3;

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
    hex: Color(0xFFFF7AC2),
    soft: Color(0xFFFFE3F2),
    deep: Color(0xFFB8186A),
    light: Color(0xFFFF9BD0),
  ),
  PaletteColor(
    id: 'music',
    name: 'เพลง',
    hex: Color(0xFFC5F04A),
    soft: Color(0xFFEEF8CF),
    deep: Color(0xFF4A6B00),
  ),
  PaletteColor(
    id: 'work',
    name: 'ทำงาน',
    hex: Color(0xFF8C9BFF),
    soft: Color(0xFFE6E9FF),
    deep: Color(0xFF3A48C9),
    light: Color(0xFFA9B4FF),
  ),
  PaletteColor(
    id: 'cloud',
    name: 'คลาวด์/จัดเก็บ',
    hex: Color(0xFF5FD6C8),
    soft: Color(0xFFDDF6F2),
    deep: Color(0xFF0B6E62),
  ),
  PaletteColor(
    id: 'fitness',
    name: 'สุขภาพ/ฟิตเนส',
    hex: Color(0xFFFF9F5A),
    soft: Color(0xFFFFEBDD),
    deep: Color(0xFFA34A0F),
  ),
  PaletteColor(
    id: 'learn',
    name: 'เรียนรู้',
    hex: Color(0xFFB69CFF),
    soft: Color(0xFFEFE9FF),
    deep: Color(0xFF5B3FD0),
  ),
  PaletteColor(
    id: 'other',
    name: 'อื่น ๆ',
    hex: Color(0xFF8F8DA0),
    soft: Color(0xFFECEAF3),
    deep: Color(0xFF55536A),
    light: Color(0xFFB3B1C2),
  ),
];
