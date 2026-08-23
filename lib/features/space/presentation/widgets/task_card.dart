import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:flutter/material.dart';

/// การ์ดงานหนึ่งใบในรายการของ Space
///
/// ticket 05 จะเติมช่องติ๊กด้านซ้าย ticket 06 จะเติมชิปช่วงวันที่ด้านขวา
class TaskCard extends StatelessWidget {
  const TaskCard({required this.task, required this.onTap, super.key});

  final Task task;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final detail = task.detail.trim();

    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          decoration: BoxDecoration(
            color: t.surface,
            border: Border.all(color: t.line),
            borderRadius: BorderRadius.circular(radiusCard),
            boxShadow: t.shadowCard,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(task.title, style: text.bodyMedium),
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
            ],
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
