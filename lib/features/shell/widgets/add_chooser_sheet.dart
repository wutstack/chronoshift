import 'dart:async';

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
///
/// ตัวเลือกเป็นปุ่มใหญ่พื้นสีของแต่ละชนิด ไล่ขึ้นทีละปุ่มห่างกัน
/// [motionStagger] ลดการเคลื่อนไหวแล้วขึ้นครบทันที
class AddChooserSheet extends StatefulWidget {
  const AddChooserSheet({required this.choices, super.key});

  final List<AddChoice> choices;

  @override
  State<AddChooserSheet> createState() => _AddChooserSheetState();
}

class _AddChooserSheetState extends State<AddChooserSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(vsync: this);

  /// ช่วงของแต่ละปุ่มบนเส้นเวลารวม — `null` จนกว่าจะรู้ว่าลดการเคลื่อนไหวไหม
  List<Animation<double>>? _slots;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_slots != null) return;
    final count = widget.choices.length;
    if (context.motion(motionSheet) == Duration.zero) {
      _enter.value = 1;
      _slots = List.filled(count, _enter);
      return;
    }
    // ปุ่มแรกขึ้นเต็มใน motionSheet ปุ่มถัดไปเริ่มช้ากว่ากันทีละ motionStagger
    final total = motionSheet + motionStagger * (count - 1);
    _enter.duration = total;
    _slots = [
      for (var index = 0; index < count; index++)
        CurvedAnimation(
          parent: _enter,
          curve: Interval(
            (motionStagger * index).inMicroseconds / total.inMicroseconds,
            (motionStagger * index + motionSheet).inMicroseconds /
                total.inMicroseconds,
            curve: curveSheet,
          ),
        ),
    ];
    unawaited(_enter.forward());
  }

  @override
  void dispose() {
    for (final slot in _slots ?? const <Animation<double>>[]) {
      if (slot is CurvedAnimation) slot.dispose();
    }
    _enter.dispose();
    super.dispose();
  }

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
        for (final (index, choice) in widget.choices.indexed)
          _Rise(
            animation: _slots![index],
            child: _ChoiceButton(choice: choice),
          ),
      ],
    );
  }
}

/// จางเข้าและขยับขึ้นจากด้านล่าง 12px
class _Rise extends StatelessWidget {
  const _Rise({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: animation,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, 12 * (1 - animation.value)),
          child: child,
        ),
        child: child,
      ),
    );
  }
}

class _ChoiceButton extends StatelessWidget {
  const _ChoiceButton({required this.choice});

  final AddChoice choice;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final fill = choice.lens.accent.hex;
    final ink = t.inkOnAccent;
    final shape = BorderRadius.circular(radiusNavSegment);
    void choose() => Navigator.of(context).pop(choice);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        button: true,
        label: choice.title,
        hint: choice.description,
        // excludeSemantics ตัด action แตะของ InkWell ออกไปด้วย ต้องใส่คืนที่นี่
        onTap: choose,
        excludeSemantics: true,
        child: Material(
          color: fill,
          borderRadius: shape,
          child: InkWell(
            borderRadius: shape,
            onTap: choose,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: ink,
                      borderRadius: BorderRadius.circular(radiusInput - 2),
                    ),
                    child: Icon(choice.lens.icon, size: 23, color: fill),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          choice.title,
                          style: text.headlineSmall!.copyWith(color: ink),
                        ),
                        Text(
                          choice.description,
                          style: text.bodySmall!.copyWith(color: ink),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.chevron_right_rounded, color: ink),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
