import 'package:chronoshifts/core/domain/date_status.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:flutter/material.dart';

/// ชิปสถานะของช่วงวันที่ ("เลยกำหนด", "กำลังทำ", "อนาคต", "ไม่มีวันที่")
///
/// ตัวช่วงวันที่อยู่ใต้ชื่องานเป็นข้อความธรรมดา ชิปบอกแค่สถานะ ตาม artboard
/// "Space" ของ Pop Bento
class DateStatusChip extends StatelessWidget {
  const DateStatusChip({required this.status, super.key});

  final DateStatus status;

  /// ความกว้างที่ชิปต้องใช้ ณ ขนาดตัวอักษรปัจจุบัน ให้แถวตัดสินได้ว่าวางชิป
  /// ข้างชื่องานได้ไหม
  static double widthOf(BuildContext context, DateStatus status) =>
      StatusChip.widthOf(
        context,
        status.label,
        hasIcon: status == DateStatus.overdue,
      );

  @override
  Widget build(BuildContext context) {
    final colors = context.tokens.statusChipColors(status);

    return StatusChip(
      label: status.label,
      background: colors.background,
      foreground: colors.foreground,
      // ไอคอนกำกับเพราะเลยกำหนดเป็นเรื่องเดียวที่ต้องรีบ
      // ผู้ที่แยกสีแดงไม่ออกต้องเห็นเหมือนกัน
      icon: status == DateStatus.overdue ? Icons.error_outline_rounded : null,
    );
  }
}

/// ป้ายสถานะทรงยาวมน: คำบนพื้นอ่อน มีไอคอนนำหน้าได้
///
/// [DateStatusChip] และป้าย "ครบกำหนด" / "ช่วงทำงาน" ในมุมมองวันนี้ของ Time
/// ใช้ตัวนี้ แถวงานจะวัดความกว้างของป้ายได้แบบเดียวกัน
class StatusChip extends StatelessWidget {
  const StatusChip({
    required this.label,
    required this.background,
    required this.foreground,
    this.icon,
    super.key,
  });

  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;

  static const _padding = EdgeInsets.symmetric(horizontal: 9, vertical: 3);
  static const _iconSize = 12.0;
  static const _iconGap = 4.0;

  static TextStyle _style(BuildContext context) =>
      Theme.of(context).textTheme.labelSmall!;

  /// ความกว้างที่ป้าย [label] ต้องใช้ ณ ขนาดตัวอักษรปัจจุบัน
  static double widthOf(
    BuildContext context,
    String label, {
    bool hasIcon = false,
  }) =>
      singleLineWidth(context, label, _style(context)) +
      _padding.horizontal +
      (hasIcon ? _iconSize + _iconGap : 0);

  /// ความกว้างของป้ายนี้ ณ ขนาดตัวอักษรปัจจุบัน
  double widthIn(BuildContext context) =>
      widthOf(context, label, hasIcon: icon != null);

  @override
  Widget build(BuildContext context) {
    final icon = this.icon;

    // ไม่เป็นโหนดแยก คำสถานะรวมเข้ากับแถวที่ชิปอยู่ screen reader จึงได้ยิน
    // ชื่องาน วันที่ และสถานะในครั้งเดียว
    return Semantics(
      label: label,
      child: ExcludeSemantics(
        child: Container(
          padding: _padding,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(radiusStatusChip),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: _iconSize, color: foreground),
                const SizedBox(width: _iconGap),
              ],
              // ตัวอักษร 2 เท่าบนจอ 320 ชิปที่ลงไปอยู่ใต้ชื่ออาจยังกว้างเกินแถว
              // ให้ตัดบรรทัดในชิปดีกว่าล้น
              Flexible(
                child: Text(
                  label,
                  style: _style(context).copyWith(color: foreground),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
