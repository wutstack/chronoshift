import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:flutter/material.dart';

/// ปุ่มเลือกทรงยาวมน พื้นจมตอนไม่ได้เลือก พื้นทึบสีของชนิดตอนเลือก
///
/// ใช้กับปุ่มลัดของตัวเลือกวันที่ ปุ่มความยาวนัด และปุ่มเวลาเดินทาง
/// ให้ปุ่มเลือกค่าด่วนทั้งแอปหน้าตาเดียวกัน
class PillChip extends StatelessWidget {
  const PillChip({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
    this.semanticsLabel,
    this.enabled = true,
    super.key,
  });

  final String label;

  /// ชื่อเต็มให้ screen reader เมื่อคำบนปุ่มสั้นจนกำกวม เช่น "30"
  /// `null` = อ่าน [label]
  final String? semanticsLabel;
  final bool selected;
  final PaletteColor accent;
  final VoidCallback onTap;

  /// `false` = กดไม่ได้ เช่น ความยาวนัดที่จะข้ามเที่ยงคืน
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = Theme.of(context).textTheme.labelLarge!.copyWith(
      color: !enabled
          ? t.ink3
          : selected
          ? t.inkOnAccent
          : t.ink,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
    );

    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      selected: selected,
      label: semanticsLabel ?? label,
      child: GestureDetector(
        onTap: enabled
            ? () {
                hapticSelect(context);
                onTap();
              }
            : null,
        child: MinTapTarget(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: selected && enabled ? accent.hex : t.sunk,
              borderRadius: BorderRadius.circular(radiusChip),
            ),
            child: ExcludeSemantics(child: Text(label, style: style)),
          ),
        ),
      ),
    );
  }
}
