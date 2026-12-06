import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/service_icon.dart';
import 'package:chronoshifts/features/sub/presentation/sub_category_style.dart';
import 'package:flutter/material.dart';

/// ไอคอนของบริการ (Service icon ใน `CONTEXT.md`) ตัวเดียวที่ใช้ทุกจอ
///
/// [icon] เป็น key ที่รู้จัก → ตัวอักษรของบริการบนสีแบรนด์ ไม่มี หรือเป็น
/// key ที่แอปรุ่นนี้ไม่รู้จัก → ตัวอักษรตัวแรกของ [name] บนสีทึบของหมวดแบบเดิม
/// [dimmed] คือบริการที่ยกเลิกแล้ว: พื้น `sunk` ตัวอักษร `ink2`
///
/// ไม่อยู่ใน semantics — ทุกที่ที่วางไอคอนมีชื่อบริการอยู่ข้าง ๆ หรือบนปุ่มที่
/// ครอบอยู่แล้ว ชื่อที่ปุ่มควรอ่านได้จาก [serviceIconLabel]
class ServiceIconTile extends StatelessWidget {
  const ServiceIconTile({
    required this.name,
    required this.category,
    required this.icon,
    required this.size,
    this.dimmed = false,
    super.key,
  });

  /// ไอคอนของบริการที่บันทึกแล้ว ยกเลิกแล้วเป็นแบบหรี่
  ServiceIconTile.of(
    Subscription subscription, {
    required double size,
    Key? key,
  }) : this(
         name: subscription.name,
         category: subscription.category,
         icon: subscription.icon,
         size: size,
         dimmed: subscription.status == SubscriptionStatus.cancelled,
         key: key,
       );

  final String name;
  final SubCategory category;

  /// key ใน `serviceIconCatalog` หรือ `null`
  final String? icon;
  final double size;
  final bool dimmed;

  /// แถวบริการในรายการของปฏิทิน — ขนาดเล็กสุดที่รองรับ
  static const small = 28.0;

  /// การ์ดเล็กใน Today
  static const compact = 40.0;

  /// การ์ดในหน้า Sub
  static const card = 44.0;

  /// ตัวเลือกไอคอน
  static const option = 56.0;

  /// ข้างช่องชื่อในฟอร์ม
  static const large = 64.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final service = serviceIconOf(icon);
    final style = _letterStyle(Theme.of(context).textTheme, size);
    final largeText = style.fontSize! >= minLargeBoldTextSize;

    final Color fill;
    final Color ink;
    if (dimmed) {
      fill = t.sunk;
      ink = t.ink2;
    } else if (service != null) {
      fill = Color(service.brandColor);
      ink = t.brandLetterInk(
        fill: fill,
        letter: Color(service.letterColor),
        largeText: largeText,
      );
    } else {
      fill = categoryColorOf(category).hex;
      ink = t.inkOnFill(fill);
    }
    final edge = dimmed ? null : t.blendingFillEdgeOf(fill);
    // ชื่อบริการถูกบังคับไม่ว่างตั้งแต่ชั้น use case แต่ฟอร์มส่งชื่อที่กำลัง
    // พิมพ์มา ซึ่งยังว่างได้ ตัดตามตัวที่ตาเห็น ไม่ใช่ UTF-16 ไม่งั้นอีโมจิ
    // ตัวแรกจะแตกเป็นสี่เหลี่ยม
    final trimmed = name.trim();
    final letter =
        service?.letter ??
        (trimmed.isEmpty ? null : trimmed.characters.first.toUpperCase());

    // กล่องขนาดคงที่ ตัวอักษรขยายตามเครื่องจะล้นกล่อง ชื่อข้าง ๆ ขยายแทน
    return ExcludeSemantics(
      child: MediaQuery.withNoTextScaling(
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill,
            border: edge == null ? null : Border.all(color: edge),
            borderRadius: BorderRadius.circular(radiusOf(size)),
          ),
          child: letter == null
              ? Icon(Lens.sub.icon, size: size * 0.45, color: ink)
              : Text(letter, style: style.copyWith(color: ink)),
        ),
      ),
    );
  }

  /// มุมโค้งตามขนาด: 9 ที่ 28, 14 ที่ 44, 20 ที่ 64 ตามภาพ
  static double radiusOf(double size) => size * 0.32;

  /// ตัวอักษรใหญ่หนาตามขนาดกล่อง บทบาทจาก `AppTheme` ไม่ตั้งขนาดเอง
  static TextStyle _letterStyle(TextTheme text, double size) {
    final style = switch (size) {
      >= 60 => text.headlineMedium!,
      >= 50 => text.titleLarge!,
      >= 36 => text.headlineSmall!,
      _ => text.labelLarge!,
    };
    return style.copyWith(fontWeight: FontWeight.w800);
  }
}

/// ชื่อของไอคอนให้ screen reader อ่าน เช่น "Netflix" หรือ "ตัวอักษร"
String serviceIconLabel(String? key) => serviceIconOf(key)?.name ?? 'ตัวอักษร';
