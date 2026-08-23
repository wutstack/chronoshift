import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:flutter/material.dart';

/// มุมโค้งจากดีไซน์ (ไม่ขึ้นกับธีม)
const radiusCard = 18.0;
const radiusButton = 14.0;
const radiusChip = 999.0;
const radiusSheet = 30.0;
const radiusInput = 13.0;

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
