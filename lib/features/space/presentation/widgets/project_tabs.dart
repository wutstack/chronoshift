import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:flutter/material.dart';

/// แถบกรองด้านบนของ Space — "ทั้งหมด" นำหน้าเสมอ ตามด้วยโปรเจกต์ทั้งหมด
class ProjectTabs extends StatelessWidget {
  const ProjectTabs({
    required this.projects,
    required this.selectedId,
    required this.onSelect,
    super.key,
  });

  final List<Project> projects;

  /// `null` = ทั้งหมด
  final String? selectedId;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        children: [
          _Tab(
            label: 'ทั้งหมด',
            selected: selectedId == null,
            onTap: () => onSelect(null),
          ),
          for (final project in projects)
            _Tab(
              label: project.name,
              selected: selectedId == project.id,
              color: paletteColorOf(project.color),
              onTap: () => onSelect(project.id),
            ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
  });

  final String label;
  final bool selected;

  /// `null` = แท็บ "ทั้งหมด" ซึ่งใช้สีของ Lens Space
  final PaletteColor? color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final dotColor = color;

    final background = selected
        ? (dotColor == null ? spaceAccent.hex : t.surfaceOf(dotColor))
        : t.surface;
    final foreground = selected
        ? (dotColor == null ? t.inkOnAccent : t.inkOf(dotColor))
        : t.ink2;
    final border = selected && dotColor != null ? dotColor.hex : t.line;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          onTap: onTap,
          child: MinTapTarget(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: background,
                border: Border.all(
                  color: selected && dotColor == null
                      ? Colors.transparent
                      : border,
                ),
                borderRadius: BorderRadius.circular(radiusChip),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (dotColor != null) ...[
                    ProjectDot(color: dotColor, size: 8),
                    const SizedBox(width: 7),
                  ],
                  Text(
                    label,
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
