import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:flutter/material.dart';

/// แถบล่าง: ปุ่มสลับ Lens แบบ pill กับปุ่ม +
///
/// แต่ละช่องเป็นไอคอนเหนือชื่อ สี่ช่องจึงพอบนจอกว้าง 320 ที่ตัวอักษร 1.3 เท่า
/// pill เป็นพื้นโปร่งที่เบลอเนื้อหาซึ่งเลื่อนผ่านข้างใต้ ช่องที่เลือกเป็นก้อนสี
/// ทึบของ Lens นั้นที่เลื่อนไปมา ส่วนปุ่ม + เป็นพื้นทึบของธีมทุก Lens
/// (ADR-0009)
class LensNavBar extends StatelessWidget {
  const LensNavBar({
    required this.lenses,
    required this.current,
    required this.onSelect,
    required this.onAdd,
    this.addOpen = false,
    super.key,
  });

  /// Lens ที่แสดงจริงในแถบ (ซ่อน Sub ได้จากตั้งค่า)
  final List<Lens> lenses;
  final Lens current;
  final ValueChanged<Lens> onSelect;
  final VoidCallback onAdd;

  /// ตัวเลือกของปุ่ม + เปิดอยู่ — ปุ่มหมุนเป็น ×
  final bool addOpen;

  /// ขนาดปุ่ม + ใกล้เคียงความสูงของ pill จะได้อยู่แนวเดียวกัน
  static const _fabSize = 60.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    // บน Today ปุ่ม + ไม่ได้เปิดฟอร์มตรง แต่ให้เลือกก่อนว่าจะเพิ่มอะไร
    final chooser = current == Lens.today;
    final media = MediaQuery.of(context);
    final bottomSystemInset = math.max(
      media.viewPadding.bottom,
      media.systemGestureInsets.bottom,
    );

    // ช่องแบ่งความกว้างเท่ากัน ตัวใหญ่กว่านี้ชื่อ Lens จะเหลือตัวเดียว
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Container(
        padding: EdgeInsets.fromLTRB(16, 14, 16, 14 + bottomSystemInset),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [t.bg, t.bg, t.bg.withValues(alpha: 0)],
            stops: const [0, 0.58, 1],
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: _Pill(
                lenses: lenses,
                current: current,
                onSelect: onSelect,
              ),
            ),
            const SizedBox(width: 10),
            Semantics(
              button: true,
              label: chooser ? 'เพิ่ม' : 'เพิ่ม${current.label}',
              hint: chooser ? 'เปิดตัวเลือก' : null,
              child: Container(
                width: _fabSize,
                height: _fabSize,
                decoration: BoxDecoration(
                  color: t.solid,
                  borderRadius: BorderRadius.circular(radiusFab),
                  boxShadow: t.shadowCard,
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(radiusFab),
                    onTap: onAdd,
                    child: AnimatedRotation(
                      // หมุน 45° จาก + เป็น ×
                      turns: addOpen ? 0.125 : 0,
                      duration: context.motion(motionFab),
                      curve: curveFab,
                      child: Icon(
                        Icons.add_rounded,
                        size: 28,
                        color: t.solidFg,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.lenses,
    required this.current,
    required this.onSelect,
  });

  final List<Lens> lenses;
  final Lens current;
  final ValueChanged<Lens> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shape = BorderRadius.circular(radiusNavPill);

    // เงาอยู่นอก ClipRRect ไม่งั้นถูกตัดทิ้งไปกับขอบ
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: shape, boxShadow: t.shadowCard),
      child: ClipRRect(
        borderRadius: shape,
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: glassBlurSigma,
            sigmaY: glassBlurSigma,
          ),
          child: Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: t.glass,
              border: Border.all(color: t.raisedBorder ?? t.line),
              borderRadius: shape,
            ),
            child: _segments(context),
          ),
        ),
      ),
    );
  }

  Widget _segments(BuildContext context) {
    final index = lenses.indexOf(current).clamp(0, lenses.length - 1);
    final duration = context.motion(motionNav);

    return LayoutBuilder(
      builder: (context, constraints) {
        final segmentWidth = constraints.maxWidth / lenses.length;
        return Stack(
          children: [
            AnimatedPositioned(
              duration: duration,
              curve: curveNav,
              left: segmentWidth * index,
              top: 0,
              bottom: 0,
              width: segmentWidth,
              // ก้อนทึบทับพื้นโปร่ง ชื่อช่องที่เลือกจึงไม่ขึ้นกับเนื้อหาข้างใต้
              child: AnimatedContainer(
                duration: duration,
                curve: curveNavFill,
                decoration: BoxDecoration(
                  color: current.accent.hex,
                  borderRadius: BorderRadius.circular(radiusNavSegment),
                ),
              ),
            ),
            Row(
              children: [
                for (final lens in lenses)
                  Expanded(
                    child: _Segment(
                      lens: lens,
                      selected: lens == current,
                      onTap: () => onSelect(lens),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.lens,
    required this.selected,
    required this.onTap,
  });

  final Lens lens;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final label = Theme.of(context).textTheme.labelSmall!;
    // ช่องที่เลือกวางบนพื้นทึบสีสดของ Lens ตัวอักษรเกือบดำผ่านทุกสี
    final color = selected ? t.inkOnAccent : t.ink2;

    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: MinTapTarget(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ไอคอนไม่ได้แทนคำ ชื่อ Lens ข้างล่างคือสิ่งที่ถูกอ่านออกเสียง
                Icon(lens.icon, size: 21, color: color),
                const SizedBox(height: 2),
                Text(
                  lens.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: label.copyWith(
                    color: color,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
