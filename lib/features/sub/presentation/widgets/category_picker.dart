import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/presentation/sub_category_style.dart';
import 'package:flutter/material.dart';

/// เลือกหมวดหมู่ของบริการเป็นชิปเจ็ดหมวด (artboard "เพิ่ม Subscription")
///
/// ชิปที่เลือกเป็นพื้นทึบสีของหมวด ชิปอื่นเป็นเส้นขอบกับจุดสีของหมวด
class CategoryPicker extends StatelessWidget {
  const CategoryPicker({
    required this.selected,
    required this.onSelect,
    super.key,
  });

  final SubCategory selected;
  final ValueChanged<SubCategory> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final category in SubCategory.values)
          _Option(
            category: category,
            selected: selected == category,
            onTap: () => onSelect(category),
          ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final SubCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final color = categoryColorOf(category);
    final ink = selected ? t.inkOnFill(color.hex) : t.ink;
    final edge = selected ? t.fillEdgeOf(color) : t.line;

    return Semantics(
      button: true,
      selected: selected,
      label: category.label,
      child: GestureDetector(
        onTap: () {
          hapticSelect(context);
          onTap();
        },
        child: ExcludeSemantics(
          child: MinTapTarget(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
              decoration: BoxDecoration(
                color: selected ? color.hex : null,
                // ขอบโปร่งเมื่อไม่ต้องมีขอบ ชิปที่เลือกจะได้ไม่หดลงตาม
                // ความหนาของขอบ
                border: Border.all(
                  color: edge ?? Colors.transparent,
                  width: 1.5,
                ),
                borderRadius: BorderRadius.circular(radiusChip),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected ? ink : color.hex,
                    ),
                  ),
                  const SizedBox(width: 7),
                  // จอแคบมากกับตัวอักษรใหญ่ ขึ้นบรรทัดใหม่แทนการล้นชิป
                  Flexible(
                    child: Text(
                      category.label,
                      style: Theme.of(context).textTheme.labelLarge!.copyWith(
                        color: ink,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
