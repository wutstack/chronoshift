import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:flutter/material.dart';

/// ตัวเลือกหนึ่งในหลายค่าของฟอร์ม เป็นปุ่มในรางพื้น `inset` ช่องที่เลือกเป็น
/// พื้นทึบสีของชนิด เช่น รอบบิล รายวัน / รายเดือน / รายปี (artboard
/// "เพิ่ม Subscription")
///
/// วางเรียงกันในแถวเดียวเมื่อทุกชื่อพอในช่องที่แบ่งเท่ากัน ไม่พอ (จอแคบหรือ
/// ตัวอักษรใหญ่) เรียงลงมาในรางเดียวกัน ไม่หักคำไทยกลางคำอย่าง "ราย/เดือน"
class ChoiceRail<T> extends StatelessWidget {
  const ChoiceRail({
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.accent,
    required this.onSelect,
    super.key,
  });

  final List<T> values;
  final T selected;
  final String Function(T value) labelOf;
  final PaletteColor accent;
  final ValueChanged<T> onSelect;

  static const _inset = 4.0;
  static const _padding = 8.0;

  static TextStyle _style(BuildContext context) =>
      Theme.of(context).textTheme.bodyLarge!;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = _style(context);

    return Container(
      padding: const EdgeInsets.all(_inset),
      decoration: BoxDecoration(
        color: t.inset,
        borderRadius: BorderRadius.circular(radiusInput),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final share = constraints.maxWidth / values.length;
          final fits = values.every(
            (value) =>
                singleLineWidth(context, labelOf(value), style) +
                    _padding * 2 <=
                share,
          );
          final options = [
            for (final value in values)
              _Option(
                label: labelOf(value),
                selected: value == selected,
                accent: accent,
                onTap: () => onSelect(value),
              ),
          ];
          if (!fits) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: options,
            );
          }
          return Row(
            children: [for (final option in options) Expanded(child: option)],
          );
        },
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final PaletteColor accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          hapticSelect(context);
          onTap();
        },
        child: ExcludeSemantics(
          child: MinTapTarget(
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(
                horizontal: ChoiceRail._padding,
                vertical: 8,
              ),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? accent.hex : null,
                borderRadius: BorderRadius.circular(
                  radiusInput - ChoiceRail._inset,
                ),
              ),
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: ChoiceRail._style(context).copyWith(
                  color: selected ? t.inkOnAccent : t.ink2,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
