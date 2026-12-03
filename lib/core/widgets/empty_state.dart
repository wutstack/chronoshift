import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:flutter/material.dart';

/// ปุ่มหลักของจอว่าง ใช้กับ [EmptyState.action]
class EmptyStateAction extends StatelessWidget {
  const EmptyStateAction({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: () {
        hapticSelect(context);
        onPressed();
      },
      icon: const Icon(Icons.add_rounded, size: 18),
      label: Text(label),
    );
  }
}

/// หน้าจอว่างที่ชวนให้ผู้ใช้เริ่มต้น ใช้ร่วมกันทุก Lens
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.icon,
    required this.title,
    required this.message,
    required this.accent,
    this.action,
    super.key,
  });

  final IconData icon;
  final String title;
  final String message;
  final PaletteColor accent;

  /// ปุ่มเริ่มต้นใต้ข้อความ
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;

    return Center(
      // จอเตี้ยหรือตัวอักษรใหญ่ เนื้อหาต้องเลื่อนได้ ไม่ล้น
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(30, 0, 30, 90),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: t.surfaceOf(accent),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(icon, size: 30, color: t.inkOf(accent)),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: text.bodyLarge,
            ),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: text.bodyMedium!.copyWith(color: t.ink2, height: 1.5),
            ),
            if (action != null) ...[
              const SizedBox(height: 18),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
