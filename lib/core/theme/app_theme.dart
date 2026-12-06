import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

/// ธีมทั้งสองโหมดสร้างจาก token ชุดเดียวกันในดีไซน์ (Pop Bento, ADR-0009)
///
/// ขนาดตัวอักษรทุกค่าอยู่ใน [_textTheme] วิดเจ็ตต้องหยิบจาก
/// `Theme.of(context).textTheme` ห้ามใส่ `fontSize` ตรง ๆ
const _fontFamily = 'Anuphan';

/// ฟอนต์ของหัวข้อและตัวเลขเด่น — ใช้เฉพาะบทบาทใน [_displayRoles]
const displayFontFamily = 'Prompt';

ThemeData buildLightTheme() => _buildTheme(_lightTokens);

ThemeData buildDarkTheme() => _buildTheme(_darkTokens);

/// จังหวะเปลี่ยนสีทั้งแอปตอนสลับธีม ตาม `motionPage` ลดการเคลื่อนไหวแล้ว
/// เปลี่ยนทันที — ค่าตั้งต้นของ `MaterialApp` ไม่สนการตั้งค่านี้
///
/// เรียกจากเหนือ `MaterialApp` ซึ่งยังไม่มี `MediaQuery` จึงอ่านจากเครื่องตรง ๆ
AnimationStyle themeAnimation(BuildContext context) {
  final reduce =
      MediaQuery.maybeDisableAnimationsOf(context) ??
      View.of(
        context,
      ).platformDispatcher.accessibilityFeatures.disableAnimations;
  return AnimationStyle(
    duration: reduce ? Duration.zero : motionPage,
    curve: curvePage,
  );
}

/// ลดการเคลื่อนไหวแล้วไม่มีระลอกวงขยายตอนแตะ — ระลอกของ Material ไม่สน
/// การตั้งค่านี้ สีตอนกดยังขึ้นเหมือนเดิม จึงยังเห็นว่าแตะติด
/// (ใช้เป็น `builder` ของ `MaterialApp` route และ sheet ทุกอันจึงได้ด้วย)
Widget motionAwareInk(BuildContext context, Widget? child) {
  final content = child ?? const SizedBox.shrink();
  if (context.motion(motionTick) != Duration.zero) return content;
  return Theme(
    data: Theme.of(context).copyWith(splashFactory: NoSplash.splashFactory),
    child: content,
  );
}

const _lightTokens = AppTokens(
  dark: false,
  bg: Color(0xFFF4F3F8),
  surface: Color(0xFFFFFFFF),
  inset: Color(0xFFECEAF3),
  sunk: Color(0xFFE4E2EC),
  line: Color(0xFFD6D3E0),
  lineSoft: Color(0xFFECEAF3),
  ink: Color(0xFF121218),
  ink2: Color(0xFF55536A),
  ink3: Color(0xFF6E6C80),
  solid: Color(0xFF121218),
  solidFg: Color(0xFFFFFFFF),
  shadowCard: [
    BoxShadow(
      color: Color(0x0D121218),
      blurRadius: 2,
      offset: Offset(0, 1),
    ),
    BoxShadow(
      color: Color(0x0F121218),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ],
  shadowRaise: [
    BoxShadow(
      color: Color(0x1F121218),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ],
  glass: Color(0xF0FFFFFF),
);

const _darkTokens = AppTokens(
  dark: true,
  bg: Color(0xFF0D0D12),
  surface: Color(0xFF17171F),
  inset: Color(0xFF1C1C26),
  sunk: Color(0xFF232331),
  line: Color(0xFF2E2E3C),
  lineSoft: Color(0xFF23232E),
  ink: Color(0xFFF5F4FA),
  ink2: Color(0xFFB3B1C2),
  ink3: Color(0xFF8A889B),
  solid: Color(0xFFF5F4FA),
  solidFg: Color(0xFF0D0D12),
  // พื้นเข้มเกือบดำ เงาไม่ช่วยแยกชั้น ใช้ความต่างของพื้นแทน
  shadowCard: [],
  shadowRaise: [
    BoxShadow(
      color: Color(0x80000000),
      blurRadius: 30,
      offset: Offset(0, -8),
    ),
  ],
  glass: Color(0xF01C1C26),
);

ThemeData _buildTheme(AppTokens t) {
  final primary = t.dark ? spaceAccent.hex : spaceAccent.deep;
  final scheme = ColorScheme(
    brightness: t.dark ? Brightness.dark : Brightness.light,
    // ตัวควบคุมของ Material เช่น สวิตช์และนาฬิกาเลือกเวลา วาดด้วยสีนี้
    // เขียวมะนาวเป็นตัวอักษรบนพื้นขาวไม่ได้ ธีมสว่างจึงใช้เฉดเข้ม
    primary: primary,
    onPrimary: t.inkOnFill(primary),
    secondary: timeAccent.hex,
    onSecondary: t.inkOnFill(timeAccent.hex),
    tertiary: subAccent.hex,
    onTertiary: t.inkOnFill(subAccent.hex),
    error: t.statusOverdueFg,
    onError: t.inkOnFill(t.statusOverdueFg),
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

  final theme = ThemeData(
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

  // ThemeData.fontFamily ทับฟอนต์ของทุกบทบาทใน textTheme ตอนสร้าง จึงใส่ Prompt
  // ให้บทบาทของหัวข้อและตัวเลขหลังจากนั้น copyWith ไม่ใส่ฟอนต์ซ้ำอีก
  return theme.copyWith(textTheme: _displayRoles(theme.textTheme));
}

TextTheme _displayRoles(TextTheme text) {
  TextStyle? prompt(TextStyle? style) =>
      style?.copyWith(fontFamily: displayFontFamily);
  return text.copyWith(
    displayLarge: prompt(text.displayLarge),
    displayMedium: prompt(text.displayMedium),
    displaySmall: prompt(text.displaySmall),
    headlineLarge: prompt(text.headlineLarge),
    headlineMedium: prompt(text.headlineMedium),
    headlineSmall: prompt(text.headlineSmall),
    titleLarge: prompt(text.titleLarge),
    titleSmall: prompt(text.titleSmall),
  );
}

/// บทบาทที่ใช้ Prompt อยู่ใน [_displayRoles] ที่เหลือเป็น Anuphan
TextTheme _textTheme(Color ink) => TextTheme(
  // ตัวเลขเด่นในกล่อง bento
  displayLarge: TextStyle(
    fontSize: 64,
    fontWeight: FontWeight.w800,
    height: 1,
    letterSpacing: -1,
    color: ink,
  ),
  // ยอดเงินใหญ่ เช่น ตัดเงินจริงในเดือนนี้
  displayMedium: TextStyle(
    fontSize: 52,
    fontWeight: FontWeight.w800,
    height: 1.05,
    letterSpacing: -1,
    color: ink,
  ),
  // ตัวเลขรองตัวใหญ่ เช่น นับถอยหลังของนัดถัดไป
  displaySmall: TextStyle(
    fontSize: 30,
    fontWeight: FontWeight.w700,
    height: 1.1,
    letterSpacing: -0.5,
    color: ink,
  ),
  // หัวจอ
  headlineLarge: TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.5,
    color: ink,
  ),
  // ชื่อแบรนด์บนหน้า splash
  headlineMedium: TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    color: ink,
  ),
  // หัวหมวดและหัวการ์ดโปรเจกต์
  headlineSmall: TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: ink,
  ),
  // หัวข้อของแต่ละ Lens
  titleLarge: TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    color: ink,
  ),
  // ปุ่มหลักของฟอร์ม และวันที่ในช่องวันที่ของฟอร์ม
  titleSmall: TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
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
