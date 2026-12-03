import 'dart:math' as math;

import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:flutter/material.dart';

/// แถบล่าง: ปุ่มสลับ Lens แบบ pill กับปุ่ม + ที่เปลี่ยนสีตาม Lens
class LensNavBar extends StatelessWidget {
  const LensNavBar({
    required this.lenses,
    required this.current,
    required this.onSelect,
    required this.onAdd,
    super.key,
  });

  /// Lens ที่แสดงจริงในแถบ (ticket 13 จะซ่อน Sub ได้)
  final List<Lens> lenses;
  final Lens current;
  final ValueChanged<Lens> onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final accent = current.accent;
    final media = MediaQuery.of(context);
    final bottomSystemInset = math.max(
      media.viewPadding.bottom,
      media.systemGestureInsets.bottom,
    );

    // ปุ่มสามอันแบ่งความกว้างคงที่ ตัวใหญ่กว่านี้ชื่อ Lens จะเหลือตัวเดียว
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
              label: 'เพิ่ม${current.label}',
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: accent.hex,
                  borderRadius: BorderRadius.circular(19),
                  boxShadow: [
                    BoxShadow(
                      color: accent.hex.withValues(alpha: 0.33),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(19),
                    onTap: onAdd,
                    child: Icon(
                      Icons.add_rounded,
                      size: 26,
                      color: context.tokens.inkOnAccent,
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

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: t.surface,
        border: Border.all(color: t.line),
        borderRadius: BorderRadius.circular(17),
        boxShadow: t.shadowCard,
      ),
      child: LayoutBuilder(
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
                    color: t.surfaceOf(current.accent),
                    borderRadius: BorderRadius.circular(13),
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
      ),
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
    final label = Theme.of(context).textTheme.labelLarge!;

    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: MinTapTarget(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? lens.accent.hex : t.dotIdle,
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    lens.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: label.copyWith(
                      color: selected ? t.inkOf(lens.accent) : t.ink2,
                    ),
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
