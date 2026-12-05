import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/dashed_border.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:flutter/material.dart';

/// เลือกโปรเจกต์ที่งาน/นัดหมายจะไปสังกัด เป็นชิป (artboard "เพิ่มงาน")
///
/// "กล่องเข้า" คือค่า `null` ไม่ใช่โปรเจกต์ใบหนึ่ง ชิปที่เลือกเป็นพื้นทึบสีของ
/// ชนิดของฟอร์ม ส่วนสีของโปรเจกต์อยู่ที่สี่เหลี่ยมเล็กหน้าชื่อ
class ProjectPicker extends StatelessWidget {
  const ProjectPicker({
    required this.projects,
    required this.selectedId,
    required this.onSelect,
    this.onCreate,
    this.accent = spaceAccent,
    super.key,
  });

  final List<Project> projects;

  /// `null` = กล่องเข้า
  final String? selectedId;
  final ValueChanged<String?> onSelect;

  /// มีชิป "+ โปรเจกต์ใหม่" ต่อท้าย `null` = ไม่มี
  final VoidCallback? onCreate;
  final PaletteColor accent;

  @override
  Widget build(BuildContext context) {
    final create = onCreate;

    return Wrap(
      spacing: 8,
      // เป้าแตะสูง 48 แต่ชิปสูงแค่ 40 มีช่องไฟแนวตั้งอยู่แล้ว
      children: [
        _Option(
          label: 'กล่องเข้า',
          color: inboxColor,
          accent: accent,
          isInbox: true,
          selected: selectedId == null,
          onTap: () => onSelect(null),
        ),
        for (final project in projects)
          _Option(
            label: project.name,
            color: paletteColorOf(project.color),
            accent: accent,
            selected: selectedId == project.id,
            onTap: () => onSelect(project.id),
          ),
        if (create != null) _CreateOption(onTap: create),
      ],
    );
  }
}

const _chipHeight = 40.0;

class _Option extends StatelessWidget {
  const _Option({
    required this.label,
    required this.color,
    required this.accent,
    required this.selected,
    required this.onTap,
    this.isInbox = false,
  });

  final String label;
  final PaletteColor color;
  final PaletteColor accent;
  final bool selected;
  final bool isInbox;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final foreground = selected ? t.inkOnAccent : t.ink;
    final swatchBorder = selected || isInbox ? null : t.swatchBorderOf(color);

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
              constraints: const BoxConstraints(minHeight: _chipHeight),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: selected ? accent.hex : null,
                border: Border.all(
                  color: selected ? accent.hex : t.line,
                  width: 1.5,
                ),
                borderRadius: BorderRadius.circular(radiusChip),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isInbox)
                    Icon(Icons.inbox_outlined, size: 15, color: foreground)
                  else
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: selected ? t.inkOnAccent : color.hex,
                        border: swatchBorder == null
                            ? null
                            : Border.all(color: swatchBorder),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge!.copyWith(
                        color: foreground,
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

/// ชิปเส้นประ "+ โปรเจกต์ใหม่" เปิดฟอร์มโปรเจกต์ซ้อนบนฟอร์มนี้
class _CreateOption extends StatelessWidget {
  const _CreateOption({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Align(
      alignment: Alignment.centerLeft,
      widthFactor: 1,
      heightFactor: 1,
      child: Semantics(
        button: true,
        label: 'สร้างโปรเจกต์ใหม่',
        child: GestureDetector(
          onTap: () {
            hapticSelect(context);
            onTap();
          },
          child: MinTapTarget(
            child: DashedBorder(
              color: t.controlBorder,
              radius: _chipHeight / 2,
              child: Container(
                constraints: const BoxConstraints(minHeight: _chipHeight),
                padding: const EdgeInsets.fromLTRB(10, 8, 14, 8),
                child: ExcludeSemantics(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_rounded, size: 18, color: t.ink2),
                      const SizedBox(width: 4),
                      Text(
                        'โปรเจกต์ใหม่',
                        style: Theme.of(context).textTheme.labelLarge!.copyWith(
                          color: t.ink2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
