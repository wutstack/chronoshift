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
  ink2: Color(0xFF6B6860),
  ink3: Color(0xFF8A867C),
  solid: Color(0xFF23211C),
  solidFg: Color(0xFFFFFFFF),
  // ค่าชั่วคราวของ today-tickets/04 ดูรายการใน app_tokens.dart
  shadowCard: [
    BoxShadow(
      color: Color(0x0A282216),
      blurRadius: 2,
      offset: Offset(0, 1),
    ),
    BoxShadow(
      color: Color(0x0F282216),
      blurRadius: 22,
      offset: Offset(0, 8),
    ),
  ],
  shadowRaise: [
    BoxShadow(
      color: Color(0x1F282216),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ],
  glass: Color(0xEBFFFFFF),
  heroGradient: LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2747A3), Color(0xFF3A66D6)],
  ),
  heroShadow: [
    BoxShadow(
      color: Color(0x472F57BC),
      blurRadius: 26,
      offset: Offset(0, 12),
    ),
  ],
  heroButtonInk: Color(0xFF2747A3),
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
  ink2: Color(0xFFADA89E),
  ink3: Color(0xFF827E74),
  solid: Color(0xFFEFEDE6),
  solidFg: Color(0xFF1A1815),
  // ค่าชั่วคราวของ today-tickets/04 ดูรายการใน app_tokens.dart
  shadowCard: [
    BoxShadow(
      color: Color(0x73000000),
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
  glass: Color(0xEB221F1A),
  heroGradient: LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF21397F), Color(0xFF3253B6)],
  ),
  heroShadow: [
    BoxShadow(
      color: Color(0x66000000),
      blurRadius: 26,
      offset: Offset(0, 12),
    ),
  ],
  heroButtonInk: Color(0xFF21397F),
);

ThemeData _buildTheme(AppTokens t) {
  final scheme = ColorScheme(
    brightness: t.dark ? Brightness.dark : Brightness.light,
    // ตัวเลขบนวันที่เลือกในปฏิทินอยู่บนสีนี้ ขาวบนเขียวหลักได้แค่ 3.4:1
    primary: t.dark ? spaceAccent.hex : spaceAccent.deep,
    onPrimary: t.inkOnFill(t.dark ? spaceAccent.hex : spaceAccent.deep),
    secondary: timeAccent.hex,
    onSecondary: const Color(0xFFFFFFFF),
    tertiary: subAccent.hex,
    onTertiary: const Color(0xFFFFFFFF),
    error: t.statusOverdueFg,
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

  // ThemeData ใส่ฟอนต์ให้ textTheme ของมันเอง แต่สไตล์ที่ส่งเข้า dialogTheme
  // ไม่ผ่านขั้นตอนนั้น ถ้าไม่ใส่ตรงนี้หัวข้อ dialog จะหลุดไปใช้ฟอนต์ของระบบ
  final text = _textTheme(t.ink).apply(fontFamily: _fontFamily);
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(radiusButton),
  );
  // เป้าแตะขั้นต่ำของแอป ปุ่มจะได้ไม่ต้องตั้งเองทีละจุด
  const buttonSize = Size(0, 48);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: t.bg,
    fontFamily: _fontFamily,
    textTheme: text,
    // ปุ่มหลักทึบสีเดียวกับปุ่มบันทึกของฟอร์ม
    // ตัวอักษรขาวบนเขียวได้ contrast แค่ 3.4:1
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: t.solid,
        foregroundColor: t.solidFg,
        minimumSize: buttonSize,
        shape: buttonShape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: t.ink,
        side: BorderSide(color: t.controlBorder),
        minimumSize: buttonSize,
        shape: buttonShape,
      ),
    ),
    // สีหลักอ่อนเกินไปสำหรับตัวอักษรบนพื้นขาว ใช้เฉดที่คำนวณ contrast ไว้แล้ว
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: t.inkOf(spaceAccent)),
    ),
    datePickerTheme: DatePickerThemeData(
      subHeaderForegroundColor: t.ink2,
      todayForegroundColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? scheme.onPrimary
            : t.inkOf(spaceAccent),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: t.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusCard),
      ),
      titleTextStyle: text.titleMedium,
      contentTextStyle: text.bodyMedium!.copyWith(color: t.ink2),
    ),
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
