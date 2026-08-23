import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/domain/task_date_status.dart';
import 'package:flutter/material.dart';

/// การ์ดงานหนึ่งใบในรายการของ Space
class TaskCard extends StatelessWidget {
  const TaskCard({
    required this.task,
    required this.onTap,
    required this.onToggleDone,
    super.key,
  });

  final Task task;
  final VoidCallback onTap;
  final VoidCallback onToggleDone;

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
          _DateStatusChip(task: task),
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

/// ชิปช่วงวันที่ที่ใช้สีและ semantics บอกสถานะของช่วงวันที่
class _DateStatusChip extends StatelessWidget {
  const _DateStatusChip({required this.task});

  final Task task;

  @override
  Widget build(BuildContext context) {
    final status = dateStatus(
      task.startDate,
      task.endDate,
      today: today(),
    );
    final style = _DateStatusStyle.from(context, status);
    final range = thaiRange(task.startDate, task.endDate);
    final text = range ?? status.label;
    final semanticLabel = range == null
        ? status.label
        : '$range ${status.label}';

    return Semantics(
      container: true,
      label: semanticLabel,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: style.background,
          borderRadius: BorderRadius.circular(8),
        ),
        child: ExcludeSemantics(
          child: Text(
            text,
            style: Theme.of(context).textTheme.labelSmall!.copyWith(
              color: style.foreground,
            ),
          ),
        ),
      ),
    );
  }
}

class _DateStatusStyle {
  const _DateStatusStyle({required this.background, required this.foreground});

  final Color background;
  final Color foreground;

  factory _DateStatusStyle.from(BuildContext context, DateStatus status) {
    final t = context.tokens;
    return switch (status) {
      DateStatus.active => _DateStatusStyle(
        background: t.statusActiveBg,
        foreground: t.statusActiveFg,
      ),
      DateStatus.overdue => _DateStatusStyle(
        background: t.statusOverdueBg,
        foreground: t.statusOverdueFg,
      ),
      DateStatus.future => _DateStatusStyle(
        background: t.statusFutureBg,
        foreground: t.statusFutureFg,
      ),
      DateStatus.none => _DateStatusStyle(
        background: t.statusNoneBg,
        foreground: t.statusNoneFg,
      ),
    };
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
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 23,
          height: 23,
          decoration: BoxDecoration(
            color: done ? spaceAccent.hex : t.surface,
            border: done ? null : Border.all(color: t.controlBorder, width: 2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: done
              ? Icon(Icons.check_rounded, size: 14, color: t.inkOnAccent)
              : null,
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
