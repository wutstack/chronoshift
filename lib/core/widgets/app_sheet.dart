import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

/// เปิด bottom sheet ของแอป — ฟอร์มทุกชนิดใช้ตัวนี้ตัวเดียวกัน
///
/// ทุกฟอร์ม (โปรเจกต์ · งาน · นัดหมาย · บริการ) หน้าตาเหมือนกันหมด ถ้าปล่อยให้
/// แต่ละ ticket สร้างเอง มันจะค่อย ๆ เพี้ยนออกจากกัน
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    // ต้องเป็น Navigator ราก ไม่งั้น sheet ที่เปิดจากในหน้าของ Lens จะถูก push
    // เข้า Navigator ของสาขานั้น แล้วไปโผล่ "ใต้" แถบล่างที่ shell วางทับอยู่
    // ปุ่มในแถบล่างของ sheet จะกดไม่ได้เพราะโดนแถบล่างของแอปกินคลิกไป
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: builder,
  );
}

/// โครงของ sheet: มือจับ หัวข้อ เนื้อที่เลื่อนได้ และแถบปุ่มด้านล่าง
class SheetShell extends StatelessWidget {
  const SheetShell({
    required this.title,
    required this.accent,
    required this.children,
    this.bottomBar,
    super.key,
  });

  final String title;
  final PaletteColor accent;
  final List<Widget> children;
  final Widget? bottomBar;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(radiusSheet),
        ),
        boxShadow: t.shadowRaise,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 11, 0, 3),
            child: Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: t.line,
                borderRadius: BorderRadius.circular(radiusChip),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
            child: Row(
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.hex,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
          ?bottomBar,
        ],
      ),
    );
  }
}

/// ป้ายกำกับเหนือช่องกรอกแต่ละช่อง
class SheetField extends StatelessWidget {
  const SheetField({required this.label, required this.child, super.key});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.labelSmall!.copyWith(color: t.ink2),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// คำเตือนใต้ช่องกรอกที่ค่ายังใช้ไม่ได้ เช่น วันจบมาก่อนวันเริ่ม
///
/// อยู่คู่กับ [SheetField] ที่นี่เพราะทุกฟอร์มมีกติกาที่ต้องเตือนแบบเดียวกัน
/// และสีต้องมาจาก `colorScheme.error` ที่เดียว ไม่ใช่ต่างฟอร์มต่างหยิบ
class SheetError extends StatelessWidget {
  const SheetError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        message,
        style: theme.textTheme.labelSmall!.copyWith(
          color: theme.colorScheme.error,
        ),
      ),
    );
  }
}

/// แถบล่างของ sheet: ปุ่มบันทึก และปุ่มลบเฉพาะตอนแก้ไข
class SheetSaveBar extends StatelessWidget {
  const SheetSaveBar({
    required this.label,
    required this.onSave,
    this.onDelete,
    super.key,
  });

  final String label;

  /// `null` = ยังบันทึกไม่ได้ (เช่น ชื่อยังว่าง)
  final VoidCallback? onSave;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final enabled = onSave != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        8,
        18,
        18 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Row(
        children: [
          if (onDelete != null) ...[
            Semantics(
              button: true,
              label: 'ลบ',
              child: GestureDetector(
                onTap: onDelete,
                child: Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: t.statusOverdueBg,
                    border: Border.all(color: t.statusOverdueBorder),
                    borderRadius: BorderRadius.circular(radiusButton),
                  ),
                  child: Icon(
                    Icons.delete_outline_rounded,
                    color: t.statusOverdueFg,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Semantics(
              button: true,
              enabled: enabled,
              child: GestureDetector(
                onTap: onSave,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: enabled ? t.solid : t.sunk,
                    borderRadius: BorderRadius.circular(radiusButton),
                  ),
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                      color: enabled ? t.solidFg : t.ink3,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
