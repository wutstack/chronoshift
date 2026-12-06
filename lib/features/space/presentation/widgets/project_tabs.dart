import 'dart:async';

import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/lens_entrance.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/task_grouping.dart';
import 'package:flutter/material.dart';

/// ชิปกรองด้านบนของ Space เลื่อนแนวนอน — "ทั้งหมด" นำหน้าเสมอ ตามด้วยกล่องเข้า
/// ที่ปักไว้ แล้วจึงเป็นโปรเจกต์ทั้งหมด ช่องที่เลือกพื้นทึบสี Space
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
      // ต้องกว้างเต็มจอ ไม่งั้นชิปน้อย ๆ จะถูก Column ของหน้าจับไปไว้กลางจอ
      width: double.infinity,
      // ไม่ใช้ ListView ที่สร้างเฉพาะที่เห็น เพราะชิปที่ถูกเลือกจาก Lens อื่น
      // อาจอยู่นอกจอ และต้องเลื่อนตัวเองเข้ามาได้ ความสูงตามชิป ตัวอักษร
      // ใหญ่แล้วแถบสูงตาม ไม่ล้น
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        // ไม่มี padding แนวตั้ง — ความสูงทั้งหมดต้องเป็นเป้าแตะของชิป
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
              onTap: () => onSelect(inboxFilterId),
            ),
            for (final project in projects)
              _Tab(
                label: project.name,
                count: counts[project.id] ?? 0,
                selected: selectedId == project.id,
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
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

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
        duration: context.motion(motionPage),
        curve: curvePage,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final selected = widget.selected;
    final style = Theme.of(context).textTheme.labelLarge!.copyWith(
      color: selected ? t.inkOnAccent : t.ink,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
    );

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
              duration: context.motion(motionPage),
              curve: curvePage,
              // ชื่อโปรเจกต์ยาวได้ถึง 120 ตัวอักษร ชิปเดียวต้องไม่กินทั้งแถบ
              constraints: const BoxConstraints(maxWidth: 220),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
              decoration: BoxDecoration(
                // พื้นทึบสี Space คู่ตัวอักษรเกือบดำ อ่านออกทั้งสองธีม
                color: selected ? spaceAccent.hex : null,
                border: Border.all(
                  color: selected ? spaceAccent.hex : t.line,
                  width: 1.5,
                ),
                borderRadius: BorderRadius.circular(radiusChip),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: style,
                    ),
                  ),
                  if (widget.count > 0) ...[
                    const SizedBox(width: 6),
                    CountUpText('${widget.count}', style: style),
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
