import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/presentation/sub_category_style.dart';
import 'package:flutter/material.dart';

/// เลือกหมวดหมู่ของบริการ — เจ็ดหมวดตามต้นแบบ (`CategoryPicker` ใน sheet.jsx)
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
    final foreground = selected ? t.inkOf(color) : t.ink2;

    return Align(
      alignment: Alignment.centerLeft,
      widthFactor: 1,
      heightFactor: 1,
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          onTap: onTap,
          child: MinTapTarget(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
              decoration: BoxDecoration(
                color: selected ? t.surfaceOf(color) : t.surface,
                border: Border.all(
                  color: selected ? t.inkOf(color) : t.line,
                  width: 1.5,
                ),
                borderRadius: BorderRadius.circular(radiusChip),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ProjectDot(color: color, size: 8),
                  const SizedBox(width: 6),
                  Text(
                    category.label,
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall!.copyWith(color: foreground),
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
