import 'package:chronoshifts/core/domain/date_status.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:flutter/material.dart';

/// มุมโค้งจากดีไซน์ (ไม่ขึ้นกับธีม)
const radiusCard = 18.0;
const radiusButton = 14.0;
const radiusChip = 999.0;
const radiusSheet = 30.0;
const radiusInput = 13.0;
const radiusStatusChip = 8.0;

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

  /// พื้นทึบตัดกับพื้นหลัง (ป้ายบอก Lens)
  final Color solid;

  /// ตัวอักษรบนพื้นทึบ
  final Color solidFg;

  final List<BoxShadow> shadowCard;
  final List<BoxShadow> shadowRaise;

  /// พื้นหลังอ่อนของสีจากจานสี
  ///
  /// ธีมมืดใช้สีหลักผสมความโปร่งใสแทนเฉด soft ของธีมสว่าง เพราะเฉด soft
  /// ถูกออกแบบมาให้วางบนพื้นขาว เอาไปวางบนพื้นมืดจะสว่างจนแสบตา
  Color surfaceOf(PaletteColor color) =>
      dark ? color.hex.withValues(alpha: 0.14) : color.soft;

  /// สีตัวอักษร/ไอคอนที่วางบน [surfaceOf] ของสีเดียวกัน
  Color inkOf(PaletteColor color) => dark ? color.hex : color.deep;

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

  /// สีของจุดบอกสถานะที่ยังไม่ถูกเลือกในแถบล่าง
  Color get dotIdle => dark ? const Color(0xFF5C584F) : const Color(0xFFC7C3B9);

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
  Color get statusActiveFg => dark ? timeAccent.hex : const Color(0xFF2F57BC);

  /// สีพื้นชิปสถานะเลยกำหนด
  Color get statusOverdueBg =>
      dark ? _overdue.withValues(alpha: 0.14) : const Color(0xFFFBE9E6);

  /// สีเส้นขอบชิปและปุ่มลบของสถานะเลยกำหนด
  Color get statusOverdueBorder =>
      dark ? _overdue.withValues(alpha: 0.35) : const Color(0xFFEFC9C2);

  /// สีตัวอักษรชิปและปุ่มลบของสถานะเลยกำหนด
  Color get statusOverdueFg => _overdue;

  /// สีพื้นชิปสถานะอนาคต
  Color get statusFutureBg =>
      dark ? _future.withValues(alpha: 0.14) : const Color(0xFFF7EFD8);

  /// สีตัวอักษรชิปสถานะอนาคต
  Color get statusFutureFg => dark ? _future : const Color(0xFFA9791C);

  /// สีพื้นชิปที่ไม่มีวันที่
  Color get statusNoneBg =>
      dark ? inboxColor.hex.withValues(alpha: 0.14) : const Color(0xFFF0EEE9);

  /// สีตัวอักษรชิปที่ไม่มีวันที่
  Color get statusNoneFg => dark ? ink2 : const Color(0xFF8A8780);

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
