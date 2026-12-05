import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:flutter/material.dart';

/// ชนิดของที่เพิ่มได้จากปุ่ม + ของ Today
///
/// ไอคอนกับสีมาจาก Lens ที่ของชนิดนั้นอยู่ ผู้ใช้จะรู้ว่าเพิ่มแล้วไปตามดูที่ไหน
///
/// คำอธิบายต้องพอในบรรทัดเดียวบนจอ 320 ที่ตัวอักษร 1.3 เท่า และไม่มีคำทับศัพท์
/// ไม่งั้นจะหักเป็น "โปร/เจกต์" หรือ "ราย/เดือน"
/// (docs/troubleshooting/thai-text-squeezed-beside-controls.md)
enum AddChoice {
  task(
    lens: Lens.space,
    title: 'งาน',
    description: 'สิ่งที่ต้องทำ ติ๊กเสร็จได้',
  ),
  event(lens: Lens.time, title: 'นัดหมาย', description: 'ออนไลน์ หรือ ออนไซต์'),
  subscription(
    lens: Lens.sub,
    title: 'บริการ',
    description: 'ค่าบริการที่จ่ายเป็นรอบ',
  );

  const AddChoice({
    required this.lens,
    required this.title,
    required this.description,
  });

  final Lens lens;
  final String title;
  final String description;
}

/// เปิดตัวเลือกว่าจะเพิ่มอะไร คืนชนิดที่เลือก หรือ `null` เมื่อยกเลิก
///
/// ตัวเลือกปิดตัวเองก่อน แล้วผู้เรียกจึงเปิดฟอร์ม sheet สองแผ่นจะไม่ซ้อนกัน
Future<AddChoice?> showAddChooser(
  BuildContext context, {
  required bool includeSubscription,
}) {
  return showAppSheet<AddChoice>(
    context: context,
    builder: (_) => AddChooserSheet(
      choices: [
        for (final choice in AddChoice.values)
          if (includeSubscription || choice != AddChoice.subscription) choice,
      ],
    ),
  );
}

/// sheet ตัวเลือกของปุ่ม + บน Today
class AddChooserSheet extends StatelessWidget {
  const AddChooserSheet({required this.choices, super.key});

  final List<AddChoice> choices;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return SheetShell(
      title: 'เพิ่มอะไรดี',
      accent: todayAccent,
      bottomBar: const SheetCloseBar(label: 'ยกเลิก'),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            // บริการใช้ค่าตั้งต้นเดิมของฟอร์ม จึงไม่เหมารวมว่าทุกชนิดเป็นวันนี้
            'งานกับนัดหมายตั้งวันที่เป็นวันนี้ให้ก่อน แก้ได้ในฟอร์ม',
            style: Theme.of(
              context,
            ).textTheme.bodySmall!.copyWith(color: t.ink2),
          ),
        ),
        for (final choice in choices) _ChoiceRow(choice: choice),
      ],
    );
  }
}

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({required this.choice});

  final AddChoice choice;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final accent = choice.lens.accent;
    final shape = BorderRadius.circular(radiusCard);
    void choose() => Navigator.of(context).pop(choice);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        button: true,
        label: choice.title,
        hint: choice.description,
        // excludeSemantics ตัด action แตะของ InkWell ออกไปด้วย ต้องใส่คืนที่นี่
        onTap: choose,
        excludeSemantics: true,
        child: Material(
          color: t.inset,
          borderRadius: shape,
          child: InkWell(
            borderRadius: shape,
            onTap: choose,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 11, 10, 11),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: t.surfaceOf(accent),
                      borderRadius: BorderRadius.circular(radiusInput),
                    ),
                    child: Icon(
                      choice.lens.icon,
                      size: 20,
                      color: t.inkOf(accent),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(choice.title, style: text.bodyMedium),
                        const SizedBox(height: 1),
                        Text(
                          choice.description,
                          style: text.bodySmall!.copyWith(color: t.ink2),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.chevron_right_rounded, color: t.ink3),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
