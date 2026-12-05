import 'dart:math' as math;

import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/motion_size.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:flutter/material.dart';

/// เลือกสีโปรเจกต์: สีสำเร็จรูปหกสี หรือ "กำหนดเอง"
/// ด้วยเฉดสีกับความเข้มสามระดับ
///
/// ค่าเข้าออกเป็นรูปแบบเดียวกับ `projects.color` คือ id ของจานสีหรือ `#RRGGBB`
/// ผู้ใช้ไม่ต้องรู้จักรหัสสี และเลือกอย่างไรก็ได้สีที่มองเห็นบนการ์ดเสมอ
/// (กติกาเฉดและความเข้มอยู่ที่ `customColorFrom` / `customPaletteColor`)
class ProjectColorPicker extends StatefulWidget {
  const ProjectColorPicker({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String value;
  final ValueChanged<String> onChanged;

  @override
  State<ProjectColorPicker> createState() => _ProjectColorPickerState();
}

/// ความเข้มสามระดับของสีกำหนดเอง ค่าคือตำแหน่งที่ส่งให้ `customColorFrom`
enum _Tone {
  light('อ่อน', 0),
  medium('กลาง', 0.5),
  deep('เข้ม', 1);

  const _Tone(this.label, this.value);

  final String label;
  final double value;

  /// สีเก่าที่เลือกจากแถบความเข้มแบบเลื่อนได้อยู่ระหว่างระดับ ปัดไประดับใกล้สุด
  /// ตอนแสดงผลเท่านั้น สีที่บันทึกไว้ไม่เปลี่ยนจนกว่าผู้ใช้จะเลือกเอง
  static _Tone nearest(double tone) => switch (tone) {
    < 0.34 => light,
    < 0.67 => medium,
    _ => deep,
  };
}

class _ProjectColorPickerState extends State<ProjectColorPicker> {
  late bool _customOpen = isCustomColor(widget.value);

  /// สีกำหนดเองล่าสุด เลือกสีสำเร็จรูปแล้วกลับมาเปิดใหม่ต้องได้สีเดิมคืน
  late String? _lastCustom = isCustomColor(widget.value) ? widget.value : null;
  late ({double hue, double tone}) _sliders = customSlidersOf(
    paletteColorOf(widget.value).hex,
  );

  void _selectPreset(String id) {
    setState(() {
      _customOpen = false;
      _sliders = customSlidersOf(paletteColorOf(id).hex);
    });
    widget.onChanged(id);
  }

  void _openCustom() {
    final custom =
        _lastCustom ??
        colorToHex(
          // เริ่มจากเฉดของสีที่เลือกอยู่ ไม่กระโดดไปสีอื่นทันทีที่เปิด
          customColorFrom(
            hue: _sliders.hue,
            tone: _Tone.nearest(_sliders.tone).value,
          ),
        );
    setState(() {
      _customOpen = true;
      _lastCustom = custom;
      _sliders = customSlidersOf(paletteColorOf(custom).hex);
    });
    widget.onChanged(custom);
  }

  void _slide({double? hue, double? tone}) {
    final next = (hue: hue ?? _sliders.hue, tone: tone ?? _sliders.tone);
    final custom = colorToHex(customColorFrom(hue: next.hue, tone: next.tone));
    setState(() {
      _sliders = next;
      _lastCustom = custom;
    });
    widget.onChanged(custom);
  }

  @override
  Widget build(BuildContext context) {
    final isCustom = isCustomColor(widget.value);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SwatchGrid(
          children: [
            for (final color in projectColors)
              _Swatch(
                color: color,
                label: color.name,
                selected: widget.value == color.id,
                onTap: () => _selectPreset(color.id),
              ),
            _Swatch(
              color: paletteColorOf(widget.value),
              label: 'กำหนดเอง',
              selected: isCustom,
              gradient: isCustom ? null : _customSwatchGradient,
              onTap: _openCustom,
            ),
          ],
        ),
        MotionSize(
          duration: motionPage,
          curve: curvePage,
          child: _customOpen
              ? _CustomPanel(
                  hue: _sliders.hue,
                  tone: _sliders.tone,
                  onHue: (value) => _slide(hue: value),
                  onTone: (value) => _slide(tone: value),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// วงล้อสีบนปุ่มกำหนดเอง ถ้าเป็นสีเทาจะดูเหมือนปุ่มที่กดไม่ได้
final _customSwatchGradient = SweepGradient(
  colors: [
    for (final color in projectColors) color.hex,
    projectColors.first.hex,
  ],
);

const _swatchSize = 48.0;

/// วงเลือกที่ล้อมวงสี หนา [_ringWidth] เว้นจากวง [_ringGap]
const _ringWidth = 3.0;
const _ringGap = 3.0;
const double _swatchBox = _swatchSize + (_ringWidth + _ringGap) * 2;

/// วงสีพร้อมชื่อใต้วง สี่คอลัมน์ตามดีไซน์
/// เหลือสามเมื่อชื่อยาวสุดไม่พอบรรทัดเดียว
/// ชื่อสีไทยอย่าง "เขียวมรกต" ถ้าหักกลางคำจะอ่านไม่ออก
class _SwatchGrid extends StatelessWidget {
  const _SwatchGrid({required this.children});

  final List<_Swatch> children;

  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) {
    final style = _Swatch.labelStyle(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final widest = children
            .map((s) => singleLineWidth(context, s.label, style))
            .reduce(math.max);
        var columns = 4;
        double cell() =>
            (constraints.maxWidth - _gap * (columns - 1)) / columns;
        while (columns > 2 && cell() < math.max(widest, _swatchBox)) {
          columns--;
        }
        final width = cell();

        return Wrap(
          spacing: _gap,
          runSpacing: 12,
          children: [
            for (final swatch in children)
              SizedBox(width: width, child: swatch),
          ],
        );
      },
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
    this.gradient,
  });

  final PaletteColor color;
  final String label;
  final bool selected;
  final Gradient? gradient;
  final VoidCallback onTap;

  static TextStyle labelStyle(BuildContext context) => Theme.of(
    context,
  ).textTheme.bodySmall!.copyWith(fontWeight: FontWeight.w600);

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final border = gradient == null ? t.swatchBorderOf(color) : null;

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          hapticSelect(context);
          onTap();
        },
        child: ExcludeSemantics(
          child: Column(
            children: [
              Container(
                width: _swatchBox,
                height: _swatchBox,
                padding: EdgeInsets.all(
                  selected ? _ringGap : _ringWidth + _ringGap,
                ),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: selected
                      ? Border.all(color: t.ink, width: _ringWidth)
                      : null,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.hex,
                    gradient: gradient,
                    border: border == null
                        ? null
                        : Border.all(color: border, width: 1.5),
                  ),
                  child: selected
                      ? Icon(
                          Icons.check_rounded,
                          size: 24,
                          color: t.inkOnFill(color.hex),
                        )
                      : gradient != null
                      ? Icon(Icons.add_rounded, size: 22, color: t.inkOnAccent)
                      : null,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.fade,
                style: labelStyle(
                  context,
                ).copyWith(color: selected ? t.ink : t.ink2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// แผงกำหนดสีเอง กางใต้สีสำเร็จรูปเมื่อแตะ "กำหนดเอง"
class _CustomPanel extends StatelessWidget {
  const _CustomPanel({
    required this.hue,
    required this.tone,
    required this.onHue,
    required this.onTone,
  });

  final double hue;
  final double tone;
  final ValueChanged<double> onHue;
  final ValueChanged<double> onTone;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = Theme.of(
      context,
    ).textTheme.labelLarge!.copyWith(fontWeight: FontWeight.w600);
    final current = customColorFrom(hue: hue, tone: tone);
    final selectedTone = _Tone.nearest(tone);

    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: t.inset,
        borderRadius: BorderRadius.circular(radiusButton),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: Row(
              children: [
                Expanded(
                  child: Text('เฉดสี', style: style.copyWith(color: t.ink2)),
                ),
                Text(hueName(hue), style: style.copyWith(color: t.ink)),
              ],
            ),
          ),
          _HueSlider(
            hue: hue,
            thumb: current,
            rail: [
              for (var h = 0.0; h <= 360; h += 30)
                customColorFrom(hue: h, tone: tone),
            ],
            onChanged: onHue,
          ),
          const SizedBox(height: 4),
          // ไม่พอแถวเดียวให้ตัวเลือกลงไปใต้ชื่อทั้งก้อน ไม่บีบชื่อจนหักคำ
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 8,
            children: [
              ExcludeSemantics(
                child: Text('ความเข้ม', style: style.copyWith(color: t.ink2)),
              ),
              Semantics(
                container: true,
                label: 'ความเข้ม',
                child: SegmentedButton<_Tone>(
                  segments: [
                    for (final tone in _Tone.values)
                      ButtonSegment(value: tone, label: Text(tone.label)),
                  ],
                  selected: {selectedTone},
                  showSelectedIcon: false,
                  onSelectionChanged: (selected) {
                    hapticSelect(context);
                    onTone(selected.single.value);
                  },
                  // ช่องที่เลือกเป็นพื้นทึบ ไม่ใช่สีที่กำหนดเอง บางเฉด เช่น
                  // ชมพูอมม่วงระดับกลาง ไม่มีสีตัวอักษรไหนผ่าน 4.5:1 บนมัน
                  // สีจริงเห็นอยู่แล้วที่ปุ่มลาก วงสี และการ์ดตัวอย่าง
                  style: ButtonStyle(
                    textStyle: WidgetStatePropertyAll(style),
                    backgroundColor: WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.selected)
                          ? t.solid
                          : t.bg,
                    ),
                    foregroundColor: WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.selected)
                          ? t.solidFg
                          : t.ink2,
                    ),
                    side: WidgetStatePropertyAll(
                      BorderSide(color: t.controlBorder),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// [Slider] ของ Flutter วางบนรางไล่เฉดสี (`HSLColor` ผ่าน `customColorFrom`)
///
/// ใช้ตัวมาตรฐานเพราะได้การลาก การแตะ และ semantics ของ screen reader มาในตัว
/// รางของมันโปร่งใส สีที่เห็นคือแถบที่วางไว้ข้างหลัง
class _HueSlider extends StatelessWidget {
  const _HueSlider({
    required this.hue,
    required this.thumb,
    required this.rail,
    required this.onChanged,
  });

  final double hue;
  final Color thumb;
  final List<Color> rail;
  final ValueChanged<double> onChanged;

  /// ระยะจากขอบถึงจุดกึ่งกลางของปุ่มลากเมื่ออยู่สุดราง
  static const _trackInset = 18.0;
  static const _railHeight = 28.0;

  /// รางยื่นเลยจุดกึ่งกลางปุ่มลากไปเท่าครึ่งความสูง ให้ปลายมนครอบปุ่มลากได้
  static const double _railOverhang = _railHeight / 2;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Stack(
      alignment: Alignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: _trackInset - _railOverhang,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // ไล่สีจากจุดกึ่งกลางปุ่มลากตอนอยู่สุดรางทั้งสองฝั่ง ไม่ใช่จาก
              // ขอบราง สีใต้ปุ่มลากจึงตรงกับสีที่เลือกได้จริง
              final edge = _railOverhang / constraints.maxWidth * 2;
              return Container(
                height: _railHeight,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment(-1 + edge, 0),
                    end: Alignment(1 - edge, 0),
                    colors: rail,
                  ),
                  borderRadius: BorderRadius.circular(radiusChip),
                ),
              );
            },
          ),
        ),
        SliderTheme(
          data: SliderThemeData(
            trackHeight: 1,
            activeTrackColor: Colors.transparent,
            inactiveTrackColor: Colors.transparent,
            overlayColor: thumb.withValues(alpha: 0.18),
            overlayShape: const RoundSliderOverlayShape(
              overlayRadius: _trackInset,
            ),
            thumbShape: _ColorThumb(fill: thumb, ring: t.ink, shadow: t.bg),
          ),
          child: MergeSemantics(
            child: Semantics(
              label: 'เฉดสี',
              child: Slider(
                value: hue,
                max: 360,
                onChanged: onChanged,
                semanticFormatterCallback: hueName,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// ปุ่มลากที่ไส้เป็นสีที่กำลังเลือก ผู้ใช้เห็นผลใต้นิ้วทันที
class _ColorThumb extends SliderComponentShape {
  const _ColorThumb({
    required this.fill,
    required this.ring,
    required this.shadow,
  });

  final Color fill;
  final Color ring;
  final Color shadow;

  static const _radius = 18.0;
  static const _ring = 4.0;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size.fromRadius(_radius);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    context.canvas
      ..drawShadow(
        Path()..addOval(Rect.fromCircle(center: center, radius: _radius)),
        shadow,
        3,
        true,
      )
      ..drawCircle(center, _radius, Paint()..color = ring)
      ..drawCircle(center, _radius - _ring, Paint()..color = fill);
  }
}
