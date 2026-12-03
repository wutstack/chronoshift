import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:flutter/material.dart';

/// เลือกโปรเจกต์ที่งาน/นัดหมายจะไปสังกัด
///
/// "กล่องเข้า" คือค่า `null` ไม่ใช่โปรเจกต์ใบหนึ่ง — ฟอร์มนัดหมาย (ticket 08)
/// จะปิดตัวเลือกนี้ด้วย [includeInbox] เพราะนัดหมายต้องมีโปรเจกต์เสมอ
class ProjectPicker extends StatelessWidget {
  const ProjectPicker({
    required this.projects,
    required this.selectedId,
    required this.onSelect,
    this.includeInbox = true,
    super.key,
  });

  final List<Project> projects;

  /// `null` = กล่องเข้า
  final String? selectedId;
  final ValueChanged<String?> onSelect;
  final bool includeInbox;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      // เป้าแตะสูง 48 แต่ชิปสูงแค่ 36 มีช่องไฟแนวตั้งอยู่แล้ว
      children: [
        if (includeInbox)
          _Option(
            label: 'กล่องเข้า',
            color: inboxColor,
            icon: Icons.inbox_outlined,
            selected: selectedId == null,
            onTap: () => onSelect(null),
          ),
        for (final project in projects)
          _Option(
            label: project.name,
            color: paletteColorOf(project.color),
            selected: selectedId == project.id,
            onTap: () => onSelect(project.id),
          ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final PaletteColor color;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final foreground = selected ? t.inkOf(color) : t.ink2;

    return Align(
      alignment: Alignment.centerLeft,
      widthFactor: 1,
      heightFactor: 1,
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          onTap: () {
            hapticSelect(context);
            onTap();
          },
          child: MinTapTarget(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
              decoration: BoxDecoration(
                color: selected ? t.surfaceOf(color) : t.surface,
                border: Border.all(
                  color: selected ? color.hex : t.line,
                  width: 1.5,
                ),
                borderRadius: BorderRadius.circular(radiusChip),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null)
                    Icon(icon, size: 13, color: foreground)
                  else
                    ProjectDot(color: color, size: 8),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(
                        context,
                      ).textTheme.labelSmall!.copyWith(color: foreground),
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
