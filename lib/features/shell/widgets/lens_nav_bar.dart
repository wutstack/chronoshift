import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:flutter/material.dart';

/// แถบล่าง: ปุ่มสลับ Lens แบบ pill กับปุ่ม + ที่เปลี่ยนสีตาม Lens
///
/// แต่ละช่องเป็นไอคอนเหนือชื่อ สี่ช่องจึงพอบนจอกว้าง 320 ที่ตัวอักษร 1.3 เท่า
/// pill เป็นพื้นโปร่งที่เบลอเนื้อหาซึ่งเลื่อนผ่านข้างใต้
class LensNavBar extends StatelessWidget {
  const LensNavBar({
    required this.lenses,
    required this.current,
    required this.onSelect,
    required this.onAdd,
    super.key,
  });

  /// Lens ที่แสดงจริงในแถบ (ซ่อน Sub ได้จากตั้งค่า)
  final List<Lens> lenses;
  final Lens current;
  final ValueChanged<Lens> onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    // Today ไม่มีสีข้อมูลประจำ Lens ปุ่ม + จึงใช้พื้นทึบของธีม (ADR-0008)
    final neutral = current == Lens.today;
    final fab = neutral ? t.solid : current.accent.hex;
    final fabInk = neutral ? t.solidFg : t.inkOnAccent;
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
            const SizedBox(width: 11),
            Semantics(
              button: true,
              // บน Today ปุ่ม + ไม่ได้เปิดฟอร์มตรง
              // แต่ให้เลือกก่อนว่าจะเพิ่มอะไร
              label: neutral ? 'เพิ่ม' : 'เพิ่ม${current.label}',
              hint: neutral ? 'เปิดตัวเลือก' : null,
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: fab,
                  borderRadius: BorderRadius.circular(radiusFab),
                  // เงาสีเดียวกับปุ่มใช้ได้กับสี Lens แต่พื้นทึบของ Today
                  // ในธีมมืดเป็นสีสว่าง เงาจะกลายเป็นแสงฟุ้ง จึงใช้เงาของธีม
                  boxShadow: neutral
                      ? t.shadowCard
                      : [
                          BoxShadow(
                            color: fab.withValues(alpha: 0.33),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(radiusFab),
                    onTap: onAdd,
                    child: Icon(
                      Icons.add_rounded,
                      size: 26,
                      color: fabInk,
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
    final index = lenses.indexOf(current).clamp(0, lenses.length - 1);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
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
              border: Border.all(color: t.line),
              borderRadius: shape,
            ),
            child: _segments(t, index, reduceMotion),
          ),
        ),
      ),
    );
  }

  Widget _segments(AppTokens t, int index, bool reduceMotion) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final segmentWidth = constraints.maxWidth / lenses.length;
        return Stack(
          children: [
            AnimatedPositioned(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 360),
              curve: Curves.easeOutBack,
              left: segmentWidth * index,
              top: 0,
              bottom: 0,
              width: segmentWidth,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  // ทึบทับพื้นโปร่ง ชื่อช่องที่เลือกจะไม่ขึ้นกับเนื้อหาข้างใต้
                  color: Color.alphaBlend(
                    t.surfaceOf(current.accent),
                    t.surface,
                  ),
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
    final color = selected ? t.inkOf(lens.accent) : t.ink2;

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
                Icon(lens.icon, size: 20, color: color),
                const SizedBox(height: 2),
                Text(
                  lens.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: label.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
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
