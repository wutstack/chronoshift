import 'package:chronoshifts/core/domain/date_status.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:flutter/material.dart';

/// ชิปช่วงวันที่ — ข้อความคือช่วงวันที่ ส่วนสีคือสถานะ
///
/// ไทม์ไลน์ (ticket 07) กับมุมมองวัน (ticket 08) จะใช้ตัวเดียวกันนี้
class DateStatusChip extends StatelessWidget {
  const DateStatusChip({
    required this.start,
    required this.end,
    required this.today,
    this.dim = false,
    super.key,
  });

  final DateTime? start;
  final DateTime? end;
  final DateTime today;

  /// งานที่เสร็จแล้วทิ้งสีสถานะไปใช้สีเทาแทน
  ///
  /// ไม่ใช่แค่เรื่องความสวย — งานที่ปิดไปแล้วแต่เลยกำหนดยังโชว์ชิปแดงอยู่
  /// จะทำให้ผู้ใช้กวาดตาแล้วเห็นของค้างที่ไม่มีอยู่จริง
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final status = dateStatus(start, end, today: today);
    final range = thaiRange(start, end);
    final text = range ?? status.label;
    final semanticLabel = range == null
        ? status.label
        : '$range ${status.label}';
    final t = context.tokens;
    final colors = t.statusChipColors(status);

    return Semantics(
      container: true,
      label: semanticLabel,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: dim ? t.inset : colors.background,
          borderRadius: BorderRadius.circular(radiusStatusChip),
        ),
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ไอคอนกำกับเพราะเลยกำหนดเป็นเรื่องเดียวที่ต้องรีบ
              // ผู้ที่แยกสีแดงไม่ออกต้องเห็นเหมือนกัน
              if (!dim && status == DateStatus.overdue) ...[
                Icon(
                  Icons.error_outline_rounded,
                  size: 12,
                  color: colors.foreground,
                ),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  text,
                  style: Theme.of(context).textTheme.labelSmall!.copyWith(
                    color: dim ? t.ink2 : colors.foreground,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
