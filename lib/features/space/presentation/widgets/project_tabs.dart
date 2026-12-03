import 'dart:async';

import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/task_grouping.dart';
import 'package:flutter/material.dart';

/// แถบกรองด้านบนของ Space — "ทั้งหมด" นำหน้าเสมอ ตามด้วยกล่องเข้าที่ปักไว้
/// แล้วจึงเป็นโปรเจกต์ทั้งหมด
class ProjectTabs extends StatelessWidget {
  const ProjectTabs({
    required this.projects,
    required this.selectedId,
    required this.onSelect,
    this.counts = const {},
    super.key,
  });

  final List<Project> projects;

  /// `null` = ทั้งหมด, [inboxFilterId] = กล่องเข้า
  final String? selectedId;
  final ValueChanged<String?> onSelect;

  /// งานที่ยังไม่เสร็จของแต่ละกลุ่ม ใช้ key เดียวกับ `TaskGroupX.key`
  final Map<String, int> counts;

  @override
  Widget build(BuildContext context) {
    final total = counts.values.fold(0, (sum, count) => sum + count);

    return SizedBox(
      // ต้องกว้างเต็มจอ ไม่งั้นแท็บน้อย ๆ จะถูก Column ของหน้าจับไปไว้กลางจอ
      width: double.infinity,
      height: 48,
      // ไม่ใช้ ListView ที่สร้างเฉพาะที่เห็น เพราะแท็บที่ถูกเลือกจาก Lens อื่น
      // อาจอยู่นอกจอ และต้องเลื่อนตัวเองเข้ามาได้
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        // ไม่มี padding แนวตั้ง — ความสูงทั้ง 48 ต้องเป็นเป้าแตะของแท็บ
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            _Tab(
              label: 'ทั้งหมด',
              count: total,
              selected: selectedId == null,
              onTap: () => onSelect(null),
            ),
            _Tab(
              label: 'กล่องเข้า',
              count: counts[inboxFilterId] ?? 0,
              selected: selectedId == inboxFilterId,
              icon: Icons.inbox_outlined,
              onTap: () => onSelect(inboxFilterId),
            ),
            for (final project in projects)
              _Tab(
                label: project.name,
                count: counts[project.id] ?? 0,
                selected: selectedId == project.id,
                dot: paletteColorOf(project.color),
                onTap: () => onSelect(project.id),
              ),
          ],
        ),
      ),
    );
  }
}

class _Tab extends StatefulWidget {
  const _Tab({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    this.dot,
    this.icon,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  final PaletteColor? dot;

  /// ใช้แทนจุดสี — กล่องเข้าไม่ใช่โปรเจกต์จึงไม่มีจุดสีของตัวเอง
  final IconData? icon;

  @override
  State<_Tab> createState() => _TabState();
}

class _TabState extends State<_Tab> {
  @override
  void didUpdateWidget(_Tab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected && !oldWidget.selected) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollIntoView());
    }
  }

  void _scrollIntoView() {
    if (!mounted) return;
    unawaited(
      Scrollable.ensureVisible(
        context,
        alignment: 0.5,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final selected = widget.selected;
    final foreground = selected ? t.solidFg : t.ink2;
    final dot = widget.dot;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          onTap: () {
            hapticSelect(context);
            widget.onTap();
          },
          child: MinTapTarget(
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              // ชื่อโปรเจกต์ยาวได้ถึง 120 ตัวอักษร แท็บเดียวต้องไม่กินทั้งแถบ
              constraints: const BoxConstraints(maxWidth: 220),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
              decoration: BoxDecoration(
                // พื้นทึบเดียวกันทุกแท็บ อ่านออกเสมอไม่ว่าโปรเจกต์จะสีอะไร
                color: selected ? t.solid : t.surface,
                border: Border.all(color: selected ? t.solid : t.line),
                borderRadius: BorderRadius.circular(radiusChip),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.icon != null) ...[
                    Icon(widget.icon, size: 14, color: foreground),
                    const SizedBox(width: 6),
                  ] else if (dot != null) ...[
                    ProjectDot(color: dot),
                    const SizedBox(width: 7),
                  ],
                  Flexible(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelMedium!.copyWith(color: foreground),
                    ),
                  ),
                  if (widget.count > 0) ...[
                    const SizedBox(width: 6),
                    Text(
                      '${widget.count}',
                      style: text.labelSmall!.copyWith(
                        color: selected
                            ? t.solidFg.withValues(alpha: 0.7)
                            : t.ink2,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
