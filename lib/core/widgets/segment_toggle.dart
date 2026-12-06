import 'dart:async';
import 'dart:math' as math;

import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:flutter/material.dart';

/// ตัวสลับทรงยาวมนเต็มความกว้าง ช่องที่เลือกเป็นพื้นทึบสีของชนิด
///
/// ทุกช่องกว้างเท่ากันเมื่อชื่อยาวสุดพอวางบรรทัดเดียว ไม่พอแต่ชื่อทั้งหมด
/// รวมกันยังพอแถว ช่องกว้างตามชื่อแล้วแบ่งที่เหลือให้เท่ากัน ยังเต็มแถว
/// ชื่อรวมกันเกินแถว (จอแคบหรือตัวอักษรใหญ่) แถบเลื่อนแนวนอนได้ โดยเลื่อนให้
/// ช่องที่เลือกอยู่ในจอเสมอ ไม่ย่อตัวอักษรหรือหักคำไทยกลางคำ
class SegmentToggle<T> extends StatefulWidget {
  const SegmentToggle({
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.accent,
    required this.onTap,
    super.key,
  });

  final List<T> values;
  final T selected;
  final String Function(T value) labelOf;
  final PaletteColor accent;

  /// แตะช่องไหนก็เรียก รวมช่องที่เลือกอยู่ ผู้เรียกตัดสินเองว่าแตะซ้ำแล้ว
  /// ทำอะไร
  final ValueChanged<T> onTap;

  /// ระยะจากขอบแถบถึงก้อนสีของช่องที่เลือก
  static const inset = 4.0;

  /// ระยะจากชื่อถึงขอบช่อง (รวม [inset] แล้ว)
  static const segmentPadding = 16.0;

  /// แถบสูงเท่าเป้าแตะขั้นต่ำของแอป
  static const minHeight = 48.0;

  static TextStyle labelStyle(BuildContext context) =>
      Theme.of(context).textTheme.labelLarge!;

  /// ความกว้างที่ช่องของ [label] ต้องใช้ ณ ขนาดตัวอักษรปัจจุบัน
  static double segmentWidth(BuildContext context, String label) =>
      singleLineWidth(context, label, labelStyle(context)) + segmentPadding * 2;

  @override
  State<SegmentToggle<T>> createState() => _SegmentToggleState<T>();
}

class _SegmentToggleState<T> extends State<SegmentToggle<T>> {
  final _scroll = ScrollController();

  /// ตำแหน่งของช่องที่เลือกในโหมดเลื่อน ใช้เลื่อนให้อยู่ในจอหลังวาดเสร็จ
  ({double left, double right})? _selectedSpan;

  /// ค่าที่เลื่อนให้เห็นไปแล้ว — เปิดจอมาครั้งแรกกระโดดไปเลย เลื่อนแบบมี
  /// อนิเมชันเฉพาะตอนผู้ใช้เปลี่ยนช่อง ระหว่างเลื่อนแบบมีอนิเมชัน Flutter
  /// ไม่ส่งการแตะให้ช่องข้างใน แตะทันทีหลังเปิดจอจะหายเงียบ
  Object? _revealed = _none;
  static const _none = Object();

  /// ช่องที่เลือกกับความกว้างตอนสั่งเลื่อนครั้งล่าสุด
  Object? _layout;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _revealSelected() {
    final span = _selectedSpan;
    if (span == null || !_scroll.hasClients) return;
    final first = identical(_revealed, _none);
    _revealed = widget.selected;
    final position = _scroll.position;
    final viewport = position.viewportDimension;
    final target = span.left < position.pixels
        ? span.left
        : span.right > position.pixels + viewport
        ? span.right - viewport
        : null;
    if (target == null) return;
    final clamped = target.clamp(0.0, position.maxScrollExtent);
    final duration = first ? Duration.zero : context.motion(motionNav);
    if (duration == Duration.zero) {
      _scroll.jumpTo(clamped);
    } else {
      unawaited(
        _scroll.animateTo(clamped, duration: duration, curve: curvePage),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = SegmentToggle.labelStyle(context);
    final scaler = MediaQuery.textScalerOf(context);
    final height = math.max(
      SegmentToggle.minHeight,
      scaler.scale(style.fontSize!) * 1.6 + 16,
    );
    final values = widget.values;
    final widths = [
      for (final value in values)
        SegmentToggle.segmentWidth(context, widget.labelOf(value)),
    ];
    final index = values.indexOf(widget.selected);
    final border = t.raisedBorder;

    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth;
        final equal = available / values.length;
        final natural = widths.fold<double>(0, (sum, w) => sum + w);
        // เลื่อนเฉพาะตอนชื่อรวมกันเกินแถวจริง ถ้าไม่เกินแต่ใช้แถบเลื่อน
        // แถบจะหดเหลือเท่าเนื้อหาแล้วไม่เต็มแถว (เจอใน smoke ที่ 320 × 1.3)
        final fits = natural <= available;
        final spare = fits ? (available - natural) / values.length : 0.0;
        final segmentWidths = widths.every((width) => width <= equal)
            ? [for (final _ in values) equal]
            : [for (final width in widths) width + spare];
        final lefts = [
          for (var i = 0; i < values.length; i++)
            segmentWidths.take(i).fold<double>(0, (sum, w) => sum + w),
        ];
        final total = segmentWidths.fold<double>(0, (sum, w) => sum + w);

        _selectedSpan = fits || index < 0
            ? null
            : (left: lefts[index], right: lefts[index] + segmentWidths[index]);
        // เลื่อนให้เห็นเฉพาะตอนช่องที่เลือกหรือความกว้างเปลี่ยน
        // ไม่ใช่ทุกครั้งที่วาดใหม่ ผู้ใช้เลื่อนแถบดูเองแล้วจะได้ไม่ถูกดึงกลับ
        final layout = (widget.selected, constraints.maxWidth, widths.last);
        if (!fits && layout != _layout) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _revealSelected();
          });
        }
        _layout = fits ? null : layout;

        final track = SizedBox(
          width: total,
          height: height,
          child: Stack(
            children: [
              if (index >= 0)
                AnimatedPositioned(
                  duration: context.motion(motionNav),
                  curve: curveNav,
                  left: lefts[index] + SegmentToggle.inset,
                  width: segmentWidths[index] - SegmentToggle.inset * 2,
                  top: SegmentToggle.inset,
                  bottom: SegmentToggle.inset,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: widget.accent.hex,
                      borderRadius: BorderRadius.circular(radiusChip),
                    ),
                  ),
                ),
              Row(
                children: [
                  for (final (i, value) in values.indexed)
                    _Segment(
                      key: ValueKey(value),
                      width: segmentWidths[i],
                      label: widget.labelOf(value),
                      selected: i == index,
                      onTap: () => widget.onTap(value),
                    ),
                ],
              ),
            ],
          ),
        );

        return DecoratedBox(
          decoration: BoxDecoration(
            color: t.raised,
            border: border == null ? null : Border.all(color: border),
            borderRadius: BorderRadius.circular(radiusChip),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radiusChip),
            child: fits
                ? track
                : SingleChildScrollView(
                    controller: _scroll,
                    scrollDirection: Axis.horizontal,
                    child: track,
                  ),
          ),
        );
      },
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.width,
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final double width;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: width,
          height: double.infinity,
          child: ExcludeSemantics(
            child: Center(
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: SegmentToggle.labelStyle(context).copyWith(
                  color: selected ? t.inkOnAccent : t.ink2,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
