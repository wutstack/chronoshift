import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

/// ธีมทั้งสองโหมดสร้างจาก token ชุดเดียวกันในดีไซน์
///
/// ขนาดตัวอักษรทุกค่าอยู่ใน [_textTheme] วิดเจ็ตต้องหยิบจาก
/// `Theme.of(context).textTheme` ห้ามใส่ `fontSize` ตรง ๆ
const _fontFamily = 'Anuphan';

ThemeData buildLightTheme() => _buildTheme(_lightTokens);

ThemeData buildDarkTheme() => _buildTheme(_darkTokens);

const _lightTokens = AppTokens(
  dark: false,
  bg: Color(0xFFF5F4F0),
  surface: Color(0xFFFFFFFF),
  inset: Color(0xFFF4F2ED),
  sunk: Color(0xFFEFEDE7),
  line: Color(0xFFEBE8E1),
  lineSoft: Color(0xFFF1EFE9),
  ink: Color(0xFF23211C),
  ink2: Color(0xFF86837B),
  ink3: Color(0xFFB3AFA5),
  solid: Color(0xFF23211C),
  solidFg: Color(0xFFFFFFFF),
  shadowCard: [
    BoxShadow(
      color: Color(0x0A282216),
      blurRadius: 2,
      offset: Offset(0, 1),
    ),
    BoxShadow(
      color: Color(0x08282216),
      blurRadius: 6,
      offset: Offset(0, 2),
    ),
  ],
  shadowRaise: [
    BoxShadow(
      color: Color(0x1F282216),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ],
);

const _darkTokens = AppTokens(
  dark: true,
  bg: Color(0xFF171512),
  surface: Color(0xFF221F1A),
  inset: Color(0xFF2A2620),
  sunk: Color(0xFF34302A),
  line: Color(0xFF363229),
  lineSoft: Color(0xFF2A2620),
  ink: Color(0xFFF2EFE8),
  ink2: Color(0xFFA29D93),
  ink3: Color(0xFF6C685F),
  solid: Color(0xFFEFEDE6),
  solidFg: Color(0xFF1A1815),
  shadowCard: [
    BoxShadow(
      color: Color(0x66000000),
      blurRadius: 2,
      offset: Offset(0, 1),
    ),
  ],
  shadowRaise: [
    BoxShadow(
      color: Color(0x80000000),
      blurRadius: 30,
      offset: Offset(0, -8),
    ),
  ],
);

ThemeData _buildTheme(AppTokens t) {
  final scheme = ColorScheme(
    brightness: t.dark ? Brightness.dark : Brightness.light,
    primary: spaceAccent.hex,
    onPrimary: const Color(0xFFFFFFFF),
    secondary: timeAccent.hex,
    onSecondary: const Color(0xFFFFFFFF),
    tertiary: subAccent.hex,
    onTertiary: const Color(0xFFFFFFFF),
    error: const Color(0xFFCE4636),
    onError: const Color(0xFFFFFFFF),
    surface: t.surface,
    onSurface: t.ink,
    surfaceContainerLowest: t.bg,
    surfaceContainer: t.inset,
    surfaceContainerHigh: t.sunk,
    onSurfaceVariant: t.ink2,
    outline: t.line,
    outlineVariant: t.lineSoft,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: t.bg,
    fontFamily: _fontFamily,
    textTheme: _textTheme(t.ink),
    extensions: <ThemeExtension<dynamic>>[t],
  );
}

TextTheme _textTheme(Color ink) => TextTheme(
  // ชื่อแบรนด์บนหน้า splash
  headlineMedium: TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    color: ink,
  ),
  // หัวข้อของแต่ละ Lens
  titleLarge: TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    color: ink,
  ),
  // หัวข้อรอง เช่น วันที่ในมุมมองรายวัน
  titleMedium: TextStyle(
    fontSize: 16.5,
    fontWeight: FontWeight.w700,
    color: ink,
  ),
  // ปุ่มหลัก
  bodyLarge: TextStyle(
    fontSize: 15.5,
    fontWeight: FontWeight.w700,
    color: ink,
  ),
  // ข้อความในการ์ด
  bodyMedium: TextStyle(
    fontSize: 14.5,
    fontWeight: FontWeight.w500,
    height: 1.35,
    color: ink,
  ),
  // คำบรรยายใต้หัวข้อ
  bodySmall: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
  // ป้ายในแถบล่าง
  labelLarge: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
  // ป้ายบอก Lens และชิป
  labelMedium: const TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.4,
  ),
  // ชิปสถานะ
  labelSmall: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
);
