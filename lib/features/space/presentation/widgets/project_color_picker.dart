import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart';
import 'package:flutter/material.dart';

/// เลือกสีโปรเจกต์: สีสำเร็จรูปหกสี หรือกำหนดเองด้วยแถบเฉดสีกับความเข้ม
///
/// ค่าเข้าออกเป็นรูปแบบเดียวกับ `projects.color` คือ id ของจานสีหรือ `#RRGGBB`
/// ผู้ใช้ไม่ต้องรู้จักรหัสสี และเลือกอย่างไรก็ได้สีที่มองเห็นบนการ์ดเสมอ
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
          // เริ่มจากสีที่เลือกอยู่ ไม่กระโดดไปสีอื่นทันทีที่เปิด
          customColorFrom(hue: _sliders.hue, tone: _sliders.tone),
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
    final custom = colorToHex(
      customColorFrom(hue: next.hue, tone: next.tone),
    );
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
        // ช่อง 48 ของ MinTapTarget ทำให้วงกลม 36 ห่างกัน 12 อยู่แล้ว
        // ถ้าเว้นซ้ำ ปุ่มกำหนดเองจะตกไปอยู่แถวใหม่คนเดียวบนจอ 390
        Wrap(
          children: [
            for (final color in projectColors)
              _Swatch(
                color: color.hex,
                label: color.name,
                selected: widget.value == color.id,
                onTap: () => _selectPreset(color.id),
              ),
            _Swatch(
              color: paletteColorOf(widget.value).hex,
              label: 'กำหนดเอง',
              selected: isCustom,
              icon: isCustom ? null : Icons.add_rounded,
              gradient: isCustom ? null : _customSwatchGradient,
              onTap: _openCustom,
            ),
          ],
        ),
        AnimatedSize(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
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

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
    this.gradient,
    this.icon,
  });

  final Color color;
  final String label;
  final bool selected;
  final Gradient? gradient;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: () {
          hapticSelect(context);
          onTap();
        },
        child: MinTapTarget(
          // ชิดซ้ายให้วงแรกตรงกับขอบป้ายกำกับและช่องกรอก
          alignment: Alignment.centerLeft,
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              gradient: gradient,
              border: selected ? Border.all(color: t.surface, width: 3) : null,
              boxShadow: selected
                  ? [BoxShadow(color: color, spreadRadius: 2)]
                  : null,
            ),
            child: icon == null
                ? null
                : Icon(icon, size: 16, color: t.inkOnAccent),
          ),
        ),
      ),
    );
  }
}

/// แผงกำหนดสีเอง กางใต้สีสำเร็จรูปเมื่อแตะปุ่มกำหนดเอง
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

  /// คำเรียกความเข้มที่ผู้ใช้เห็น
  String get _toneName => switch (tone) {
    < 0.34 => 'อ่อน',
    < 0.67 => 'กลาง',
    _ => 'เข้ม',
  };

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final current = customColorFrom(hue: hue, tone: tone);

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      decoration: BoxDecoration(
        color: t.inset,
        borderRadius: BorderRadius.circular(radiusInput),
      ),
      child: Column(
        children: [
          _GradientSlider(
            label: 'เฉดสี',
            valueLabel: hueName(hue),
            value: hue,
            max: 360,
            thumb: current,
            colors: [
              for (var h = 0.0; h <= 360; h += 60)
                customColorFrom(hue: h, tone: tone),
            ],
            onChanged: onHue,
          ),
          _GradientSlider(
            label: 'ความเข้ม',
            valueLabel: _toneName,
            value: tone,
            max: 1,
            thumb: current,
            colors: [
              customColorFrom(hue: hue, tone: 0),
              customColorFrom(hue: hue, tone: 1),
            ],
            onChanged: onTone,
          ),
        ],
      ),
    );
  }
}

/// [Slider] ของ Flutter วางบนแถบไล่สี
///
/// ใช้ตัวมาตรฐานเพราะได้การลาก การแตะ และ semantics ของ screen reader มาในตัว
/// รางของมันโปร่งใส สีที่เห็นคือแถบที่วางไว้ข้างหลัง
class _GradientSlider extends StatelessWidget {
  const _GradientSlider({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.max,
    required this.thumb,
    required this.colors,
    required this.onChanged,
  });

  final String label;
  final String valueLabel;
  final double value;
  final double max;
  final Color thumb;
  final List<Color> colors;
  final ValueChanged<double> onChanged;

  /// ระยะจากขอบถึงจุดกึ่งกลางของปุ่มลากเมื่ออยู่สุดราง แถบสีต้องร่นเท่ากันนี้
  /// ไม่งั้นสีใต้ปุ่มลากจะไม่ตรงกับสีที่เลือกได้จริง
  static const _trackInset = 14.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = Theme.of(context).textTheme.labelSmall!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label, style: style.copyWith(color: t.ink2)),
            ),
            Text(valueLabel, style: style.copyWith(color: t.ink)),
          ],
        ),
        Stack(
          alignment: Alignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: _trackInset),
              child: Container(
                height: 12,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: colors),
                  borderRadius: BorderRadius.circular(radiusChip),
                ),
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
                thumbShape: _ColorThumb(
                  fill: thumb,
                  ring: t.surface,
                  shadow: t.ink,
                ),
              ),
              child: MergeSemantics(
                child: Semantics(
                  label: label,
                  child: Slider(
                    value: value,
                    max: max,
                    onChanged: onChanged,
                    semanticFormatterCallback: (_) => valueLabel,
                  ),
                ),
              ),
            ),
          ],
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

  static const _radius = 12.0;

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
      ..drawCircle(center, _radius - 3, Paint()..color = fill);
  }
}
