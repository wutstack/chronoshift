import 'package:chronoshifts/core/domain/date_status.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:flutter/material.dart';

// ── ค่าที่เป็นดีไซน์ชั่วคราว (today-tickets/04, ADR-0008) ────────────────
// ดีไซน์รอบนี้ยังไม่ผ่านการอนุมัติ ค่าที่เปลี่ยนหรือเพิ่มในรอบนี้มีเท่านี้
// เปลี่ยนเป็นดีไซน์จริงทีหลังด้วยการแก้ค่าเหล่านี้ ไม่ต้องไล่แก้วิดเจ็ต:
// - ค่าคงที่ในไฟล์นี้: radiusCard, radiusNavPill, radiusNavSegment,
//   radiusFab, glassBlurSigma, motionTick, motionCollapse
// - ฟิลด์ของ AppTokens (ค่าจริงอยู่ใน app_theme.dart): shadowCard, glass,
//   heroGradient, heroShadow, heroButtonInk และ getter heroInk, heroInk2,
//   heroSunk

/// มุมโค้งจากดีไซน์ (ไม่ขึ้นกับธีม)
const radiusCard = 22.0;
const radiusButton = 14.0;
const radiusChip = 999.0;
const radiusSheet = 30.0;
const radiusInput = 13.0;
const radiusStatusChip = 8.0;

/// มุมโค้งของ pill แถบล่าง ช่องที่ถูกเลือกในนั้น และปุ่ม +
const radiusNavPill = 22.0;
const radiusNavSegment = 17.0;
const radiusFab = 19.0;

/// ความเบลอของเนื้อหาที่เลื่อนผ่านใต้พื้นโปร่งของแถบล่าง
const glassBlurSigma = 14.0;

/// ช่องติ๊กเปลี่ยนเป็นติ๊กแล้ว
const motionTick = Duration(milliseconds: 180);

/// งานที่ติ๊กใน Today: เห็นเครื่องหมายถูกก่อน แล้วยุบหายไป
const motionCollapse = Duration(milliseconds: 460);

/// ความสูงมาตรฐานของ field/control ที่ต้องคงเป้าแตะอย่างน้อย 48px
const inputControlHeight = 50.0;

/// สีพื้นผิวและตัวอักษรที่ Material ColorScheme ไม่มีที่ให้เก็บ
///
/// อ่านผ่าน `Theme.of(context).extension<AppTokens>()!` หรือ `context.tokens`
/// วิดเจ็ตห้ามเช็ก `isDark` เอง — ถามผ่านเมธอดของคลาสนี้แทน
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.dark,
    required this.bg,
    required this.surface,
    required this.inset,
    required this.sunk,
    required this.line,
    required this.lineSoft,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.solid,
    required this.solidFg,
    required this.shadowCard,
    required this.shadowRaise,
    required this.glass,
    required this.heroGradient,
    required this.heroShadow,
    required this.heroButtonInk,
  });

  final bool dark;

  /// พื้นหลังของหน้าจอ
  final Color bg;

  /// พื้นของการ์ด
  final Color surface;

  /// พื้นจมระดับหนึ่ง เช่น แถบสรุป
  final Color inset;

  /// พื้นจมระดับสอง เช่น รางของตัวสลับ
  final Color sunk;

  /// เส้นขอบ
  final Color line;

  /// เส้นคั่นบาง
  final Color lineSoft;

  /// ตัวอักษรหลัก
  final Color ink;

  /// ตัวอักษรรอง
  final Color ink2;

  /// ตัวอักษรจาง
  final Color ink3;

  /// พื้นทึบตัดกับพื้นหลัง เช่น ปุ่มบันทึกและปุ่ม + ของ Today
  final Color solid;

  /// ตัวอักษรบนพื้นทึบ
  final Color solidFg;

  final List<BoxShadow> shadowCard;
  final List<BoxShadow> shadowRaise;

  /// พื้นโปร่งของแถบล่าง วางบนเนื้อหาที่เบลอด้วย [glassBlurSigma]
  ///
  /// ทึบพอให้ชื่อช่องผ่าน 4.5:1 แม้เนื้อหาข้างใต้จะเป็นสีที่แย่ที่สุด
  /// (ดำในธีมสว่าง ขาวในธีมมืด) — ถ้าโปร่งกว่านี้ต้องตรวจ `contrast_test` ใหม่
  final Color glass;

  /// พื้นไล่เฉดของการ์ดนัดถัดไปบน Today
  ///
  /// ตัวอักษร [heroInk] และ [heroInk2] ต้องผ่าน 4.5:1 ที่ทั้งสองปลายของเฉด
  final LinearGradient heroGradient;

  /// เงาของการ์ดนัดถัดไป
  final List<BoxShadow> heroShadow;

  /// ตัวอักษรบนปุ่มพื้นขาวในการ์ดนัดถัดไป เช่น ปุ่มเข้าประชุม
  final Color heroButtonInk;

  /// ตัวอักษรหลักบน [heroGradient]
  Color get heroInk => const Color(0xFFFFFFFF);

  /// ตัวอักษรรองบน [heroGradient]
  Color get heroInk2 => const Color(0xEBFFFFFF);

  /// พื้นจมบน [heroGradient] เช่น ชิปเวลาและแถบออกเดินทาง
  ///
  /// มืดลงแทนสว่างขึ้นเพราะพื้นขาวโปร่งทำให้ตัวอักษรขาวต่ำกว่า 4.5:1
  /// ที่ปลายสว่างของเฉด
  Color get heroSunk => const Color(0x29000000);

  /// พื้นหลังอ่อนของสีจากจานสี
  ///
  /// ธีมมืดใช้สีหลักผสมความโปร่งใสแทนเฉด soft ของธีมสว่าง เพราะเฉด soft
  /// ถูกออกแบบมาให้วางบนพื้นขาว เอาไปวางบนพื้นมืดจะสว่างจนแสบตา
  Color surfaceOf(PaletteColor color) =>
      dark ? color.hex.withValues(alpha: 0.14) : color.soft;

  /// สีตัวอักษร/ไอคอนที่วางบน [surfaceOf] ของสีเดียวกัน
  ///
  /// ผ่าน 4.5:1 เสมอ เพราะสีหมวดหมู่บางสีอ่อนเกินจะเป็นตัวอักษร
  /// ธีมมืดเทียบกับพื้นอ่อนบน [sunk] ซึ่งสว่างสุด จึงอ่านออกบนพื้นชั้นอื่นด้วย
  Color inkOf(PaletteColor color) => dark
      ? readableOn(
          Color.alphaBlend(color.hex.withValues(alpha: 0.14), sunk),
          color.light,
          step: 0.02,
        )
      : readableOn(
          Color.alphaBlend(color.soft, surface),
          color.deep,
          step: -0.02,
        );

  /// สีตัวอักษรบนพื้นทึบที่เป็นสีอะไรก็ได้ เช่น แถบงานบนไทม์ไลน์
  ///
  /// สีกลาง ๆ ตัวขาวอ่านไม่ออก จึงสลับเป็นดำ ซึ่งการันตีได้ 4.5:1 เสมอ
  Color inkOnFill(Color fill) =>
      contrastRatio(inkOnAccent, fill) >= minTextContrast
      ? inkOnAccent
      : const Color(0xFF000000);

  /// สีข้อความ/ไอคอนบนการ์ดสรุปของ Lens Sub
  ///
  /// ต้นแบบกำหนดธีมมืดเป็นม่วงอ่อนโดยเฉพาะเพื่อให้ contrast บนพื้นม่วงจาง
  /// สูงพอ จึงเป็น semantic token แยกจาก [inkOf] ที่ใช้กับ accent ทั่วไป
  Color get subSummaryInk => dark ? const Color(0xFFCFC4F7) : subAccent.deep;

  /// สีตัวอักษร/ไอคอนที่วางบนพื้นทึบของสี accent (ไม่ใช่บน [surfaceOf])
  ///
  /// ขาวทั้งสองธีมเพราะพื้นที่มันวางอยู่คือ `hex` ซึ่งเป็นสีเดียวกันทั้งสองธีม
  /// — ตัวที่เปลี่ยนตามธีมคือพื้นอ่อน ไม่ใช่พื้นทึบ
  Color get inkOnAccent => const Color(0xFFFFFFFF);

  /// เส้นขอบของตัวควบคุมที่ยังไม่ถูกเลือก เช่น ช่องติ๊กที่ยังไม่ติ๊ก
  ///
  /// เข้มกว่า [line] เพราะเป็นขอบของสิ่งที่กดได้ ไม่ใช่เส้นแบ่งเฉย ๆ
  /// ถ้าใช้ [line] ช่องติ๊กจะจางจนผู้ใช้ไม่รู้ว่ากดได้
  Color get controlBorder =>
      dark ? const Color(0xFF4A463E) : const Color(0xFFD6D3CA);

  // สีสถานะจาก STATUS ในต้นแบบ — ธีมมืดใช้สีหลักผสมโปร่งใสตามหลักเดียวกับ
  // surfaceOf() เพราะเฉด soft ของธีมสว่างถูกออกแบบมาให้วางบนพื้นขาว
  static const _overdue = Color(0xFFCE4636);
  static const _future = Color(0xFFDDA63C);

  /// สีพื้นชิปสถานะที่ยังอยู่ในช่วงทำงาน
  Color get statusActiveBg =>
      dark ? timeAccent.hex.withValues(alpha: 0.14) : const Color(0xFFE9EFFC);

  /// สีตัวอักษรชิปสถานะที่ยังอยู่ในช่วงทำงาน
  Color get statusActiveFg =>
      dark ? const Color(0xFF7D9BEB) : const Color(0xFF2F57BC);

  /// สีพื้นชิปสถานะเลยกำหนด
  Color get statusOverdueBg =>
      dark ? _overdue.withValues(alpha: 0.14) : const Color(0xFFFBE9E6);

  /// สีเส้นขอบชิปและปุ่มลบของสถานะเลยกำหนด
  Color get statusOverdueBorder =>
      dark ? _overdue.withValues(alpha: 0.35) : const Color(0xFFEFC9C2);

  /// สีตัวอักษรและไอคอนของสถานะเลยกำหนด
  ///
  /// ต่างจาก [statusOverdueFill] เพราะสีทึบตัวเดียวกันเป็นตัวอักษรได้แค่ 3.6:1
  /// บนพื้นมืด และ 3.9:1 บนพื้นชิปของธีมสว่าง
  Color get statusOverdueFg =>
      dark ? const Color(0xFFEC7566) : const Color(0xFFB93A2B);

  /// พื้นทึบของปุ่มอันตรายและชิปเวลาชน ใช้คู่กับ [inkOnAccent] ทั้งสองธีม
  Color get statusOverdueFill => _overdue;

  /// สีพื้นชิปสถานะอนาคต
  Color get statusFutureBg =>
      dark ? _future.withValues(alpha: 0.14) : const Color(0xFFF7EFD8);

  /// สีตัวอักษรชิปสถานะอนาคต
  Color get statusFutureFg => dark ? _future : const Color(0xFF8A6112);

  /// สีพื้นชิปที่ไม่มีวันที่
  Color get statusNoneBg =>
      dark ? inboxColor.hex.withValues(alpha: 0.14) : const Color(0xFFF0EEE9);

  /// สีตัวอักษรชิปที่ไม่มีวันที่
  Color get statusNoneFg => ink2;

  /// คู่สีของชิปสถานะตามธีมปัจจุบัน
  ({Color background, Color foreground}) statusChipColors(DateStatus status) =>
      switch (status) {
        DateStatus.active => (
          background: statusActiveBg,
          foreground: statusActiveFg,
        ),
        DateStatus.overdue => (
          background: statusOverdueBg,
          foreground: statusOverdueFg,
        ),
        DateStatus.future => (
          background: statusFutureBg,
          foreground: statusFutureFg,
        ),
        DateStatus.none => (
          background: statusNoneBg,
          foreground: statusNoneFg,
        ),
      };

  // ไม่มีที่ไหนต้องก็อปทีละฟิลด์ ถ้าวันหนึ่งต้องการค่อยเติมพารามิเตอร์
  @override
  AppTokens copyWith() => this;

  // ธีมสลับแบบทันที ไม่ได้ไล่เฉดระหว่างทาง — สลับที่ครึ่งทางพอ
  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    return t < 0.5 ? this : other;
  }
}

extension AppTokensX on BuildContext {
  /// ทางลัดอ่าน token ของธีมปัจจุบัน
  AppTokens get tokens => Theme.of(this).extension<AppTokens>()!;
}
