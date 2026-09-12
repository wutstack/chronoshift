import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/date_status_chip.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:flutter/material.dart';

/// การ์ดงานหนึ่งใบในรายการของ Space
class TaskCard extends StatelessWidget {
  const TaskCard({
    required this.task,
    required this.onTap,
    required this.onToggleDone,
    required this.today,
    super.key,
  });

  final Task task;
  final VoidCallback onTap;
  final VoidCallback onToggleDone;

  /// "วันนี้" ที่หน้าจออ่านมาให้ — การ์ดห้ามอ่านนาฬิกาเอง ไม่งั้นการ์ดแต่ละใบ
  /// จะคิดคนละเวลาตอนแอปถูกเปิดค้างคร่อมเที่ยงคืน
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final detail = task.detail.trim();

    final card = Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: t.surface,
        border: Border.all(color: t.line),
        borderRadius: BorderRadius.circular(radiusCard),
        boxShadow: task.done ? null : t.shadowCard,
      ),
      child: Row(
        children: [
          _DoneBox(done: task.done, onToggle: onToggleDone),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  task.title,
                  style: text.bodyMedium!.copyWith(
                    color: task.done ? t.ink3 : null,
                    decoration: task.done ? TextDecoration.lineThrough : null,
                  ),
                ),
                if (detail.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelMedium!.copyWith(color: t.ink2),
                    ),
                  ),
              ],
            ),
          ),
          if (task.note.trim().isNotEmpty) ...[
            const SizedBox(width: 10),
            _NoteBadge(color: t.ink3),
          ],
          const SizedBox(width: 8),
          DateStatusChip(
            start: task.startDate,
            end: task.endDate,
            today: today,
            dim: task.done,
          ),
        ],
      ),
    );

    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        // งานที่เสร็จแล้วหรี่ลงทั้งใบตามต้นแบบ แต่ยังกดเข้าไปแก้ได้อยู่
        child: task.done ? Opacity(opacity: 0.62, child: card) : card,
      ),
    );
  }
}

/// ช่องติ๊กว่าเสร็จ — กดแล้วสั่นเบา ๆ และบอกสถานะให้ screen reader
class _DoneBox extends StatelessWidget {
  const _DoneBox({required this.done, required this.onToggle});

  final bool done;
  final VoidCallback onToggle;

  void _tap(BuildContext context) {
    hapticSelect(context);
    onToggle();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      checked: done,
      label: done ? 'เสร็จแล้ว' : 'ยังไม่เสร็จ',
      child: GestureDetector(
        onTap: () => _tap(context),
        child: MinTapTarget(
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 180),
            width: 23,
            height: 23,
            decoration: BoxDecoration(
              color: done ? spaceAccent.hex : t.surface,
              border: done
                  ? null
                  : Border.all(color: t.controlBorder, width: 2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: done
                ? Icon(Icons.check_rounded, size: 14, color: t.inkOnAccent)
                : null,
          ),
        ),
      ),
    );
  }
}

/// ป้ายบอกว่างานใบนี้มีหมายเหตุ โดยไม่ต้องกางข้อความออกมาทั้งก้อน
class _NoteBadge extends StatelessWidget {
  const _NoteBadge({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.sticky_note_2_outlined, size: 12, color: color),
        const SizedBox(width: 3),
        Text(
          'หมายเหตุ',
          style: Theme.of(
            context,
          ).textTheme.labelSmall!.copyWith(color: color),
        ),
      ],
    );
  }
}
