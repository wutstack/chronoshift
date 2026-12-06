import 'dart:math' as math;

import 'package:chronoshifts/core/domain/day_time.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:flutter/material.dart';

/// ช่องของช่วงเวลาในวันที่กำลังตั้ง
enum TimeRangeField { start, end }

/// ข้อความบนจอและสำหรับ screen reader ของช่องเวลาเริ่ม/เวลาจบ
String timeFieldLabel(TimeRangeField field) => switch (field) {
  TimeRangeField.start => 'เวลาเริ่ม',
  TimeRangeField.end => 'เวลาจบ',
};

/// ช่องเวลาเริ่มกับเวลาจบวางคู่กัน
///
/// ใช้ทั้งในฟอร์มนัดและบนหัวตัวเลือกเวลา ในตัวเลือก [active] คือช่องที่วงล้อ
/// กำลังตั้ง ขอบหนาสีของชนิด ในฟอร์ม [warn] คือช่องที่ขอบเป็นสีนัดชน
/// [note] เช่น "1 ชม." อยู่กลางระหว่างสองช่อง ไม่มีก็เป็นลูกศร
class TimeRangeTiles extends StatelessWidget {
  const TimeRangeTiles({
    required this.start,
    required this.end,
    required this.accent,
    required this.onTap,
    this.note,
    this.active,
    this.warn,
    super.key,
  });

  final Duration start;
  final Duration end;
  final PaletteColor accent;
  final ValueChanged<TimeRangeField> onTap;
  final String? note;
  final TimeRangeField? active;
  final TimeRangeField? warn;

  static const _gap = 8.0;
  static const _arrowSize = 18.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return LayoutBuilder(
      builder: (context, constraints) {
        // ขอบของช่องถูกนับเป็นระยะขอบในด้วย ช่องที่กำลังตั้งขอบหนาสุด
        double needed(TimeRangeField field) =>
            (_TimeTile.padding + _TimeTile.thickBorder) * 2 +
            math.max(
              singleLineWidth(
                context,
                timeFieldLabel(field),
                _TimeTile.labelStyle(context, active: true),
              ),
              singleLineWidth(
                context,
                formatDayTime(field == TimeRangeField.start ? start : end),
                _TimeTile.valueStyle(context),
              ),
            );

        bool fits(double between) {
          final half = (constraints.maxWidth - between) / 2;
          return half >= needed(TimeRangeField.start) &&
              half >= needed(TimeRangeField.end);
        }

        Widget tile(TimeRangeField field, {String? note}) => _TimeTile(
          field: field,
          value: field == TimeRangeField.start ? start : end,
          note: note,
          active: active == field,
          warn: warn == field,
          accent: accent,
          onTap: () => onTap(field),
        );

        final label = note;
        final middle = label == null
            ? ExcludeSemantics(
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: _arrowSize,
                  color: t.ink3,
                ),
              )
            : _LengthPill(label: label);
        final middleWidth = label == null
            ? _arrowSize
            : singleLineWidth(context, label, _LengthPill.style(context)) +
                  _LengthPill.padding * 2;

        if (fits(middleWidth + _gap * 2)) {
          return Row(
            children: [
              Expanded(child: tile(TimeRangeField.start)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: _gap),
                child: middle,
              ),
              Expanded(child: tile(TimeRangeField.end)),
            ],
          );
        }
        // ไม่พอวางคู่ ช่องซ้อนกัน ความยาวย้ายไปต่อท้ายชื่อช่องเวลาจบ
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            tile(TimeRangeField.start),
            const SizedBox(height: _gap),
            tile(TimeRangeField.end, note: label),
          ],
        );
      },
    );
  }
}

class _LengthPill extends StatelessWidget {
  const _LengthPill({required this.label});

  final String label;

  static const padding = 8.0;

  static TextStyle style(BuildContext context) => Theme.of(
    context,
  ).textTheme.bodySmall!.copyWith(fontWeight: FontWeight.w600);

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      label: 'ยาว $label',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: padding, vertical: 4),
          decoration: BoxDecoration(
            color: t.sunk,
            borderRadius: BorderRadius.circular(radiusChip),
          ),
          child: Text(label, style: style(context).copyWith(color: t.ink2)),
        ),
      ),
    );
  }
}

class _TimeTile extends StatelessWidget {
  const _TimeTile({
    required this.field,
    required this.value,
    required this.active,
    required this.warn,
    required this.accent,
    required this.onTap,
    this.note,
  });

  final TimeRangeField field;
  final Duration value;
  final bool active;
  final bool warn;
  final PaletteColor accent;
  final VoidCallback onTap;
  final String? note;

  static const padding = 14.0;
  static const thickBorder = 2.0;

  static String titleOf(TimeRangeField field, String? note) {
    final name = timeFieldLabel(field);
    return note == null ? name : '$name · $note';
  }

  static TextStyle labelStyle(BuildContext context, {required bool active}) =>
      Theme.of(context).textTheme.bodySmall!.copyWith(
        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
      );

  static TextStyle valueStyle(BuildContext context) =>
      Theme.of(context).textTheme.titleLarge!;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final title = titleOf(field, note);
    final time = formatDayTime(value);
    // ขอบสีทึบของนัดชนจางเกินบนพื้นสว่าง ใช้สีตัวอักษรของสถานะแทน
    final border = warn
        ? t.statusOverdueFg
        : active
        ? t.accentInk(accent)
        : t.line;

    return Semantics(
      container: true,
      button: true,
      selected: active ? true : null,
      label: '$title $time',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          hapticSelect(context);
          onTap();
        },
        child: ExcludeSemantics(
          child: Container(
            constraints: const BoxConstraints(
              minHeight: inputControlHeight + 14,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: padding,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: t.inset,
              border: Border.all(
                color: border,
                width: active || warn ? thickBorder : 1.5,
              ),
              borderRadius: BorderRadius.circular(radiusInput),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: labelStyle(context, active: active).copyWith(
                    color: warn
                        ? t.statusOverdueFg
                        : active
                        ? t.accentInk(accent)
                        : t.ink2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(time, style: valueStyle(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// วงล้อชั่วโมง 00–23 กับนาทีทีละ 5 มีแถบเลือกตรงกลาง (แทน `showTimePicker`)
///
/// นาทีใน [keepMinutes] และนาทีของ [value] ตอนเปิดอยู่ในวงนาทีด้วยถึงจะ
/// ไม่ลงทีละ 5 (`wheelMinutes`) เวลาที่บันทึกไว้จึงไม่ถูกปัดเงียบ ๆ
///
/// แจ้ง [onChanged] ทุกครั้งที่ค่าตรงกลางเปลี่ยนระหว่างเลื่อน ส่วนการสั่นเกิด
/// ตอนวงล้อหยุดที่ค่าใหม่เท่านั้น ไม่ใช่ทุกช่องที่เลื่อนผ่าน
class TimeWheel extends StatefulWidget {
  const TimeWheel({
    required this.value,
    required this.onChanged,
    required this.accent,
    this.keepMinutes = const [],
    super.key,
  });

  final Duration value;
  final ValueChanged<Duration> onChanged;
  final PaletteColor accent;
  final Iterable<int> keepMinutes;

  @override
  State<TimeWheel> createState() => _TimeWheelState();
}

class _TimeWheelState extends State<TimeWheel> {
  static const int _hours = Duration.hoursPerDay;
  static const int _visibleItems = 5;
  static const _maxTextScale = 1.3;

  late Set<int> _kept;
  late List<int> _minutes;
  late FixedExtentScrollController _hourController;
  late FixedExtentScrollController _minuteController;
  late int _hour;
  late int _minuteIndex;

  /// ค่าที่วงล้อแจ้งออกไปล่าสุด ค่าที่ส่งกลับมาไม่ตรงกับนี้คือค่าที่เปลี่ยน
  /// จากข้างนอก เช่น ปุ่มความยาวนัด วงล้อต้องหมุนไปหาค่านั้นเอง
  late Duration _reported;

  /// ค่าที่วงล้อหยุดนิ่งครั้งล่าสุด
  late Duration _settled;

  /// สร้างวงล้อใหม่ทุกครั้งที่ค่าเปลี่ยนจากข้างนอก ไม่ต้องสั่งหมุนระหว่าง
  /// build ซึ่งจะยิงค่ากลางทางกลับไปหาฟอร์ม
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _kept = {...widget.keepMinutes};
    _reset(widget.value);
  }

  void _reset(Duration value) {
    final minute = value.inMinutes % Duration.minutesPerHour;
    _kept.add(minute);
    _minutes = wheelMinutes(_kept);
    _hour = value.inHours.clamp(0, _hours - 1);
    _minuteIndex = _minutes.indexOf(minute);
    _hourController = FixedExtentScrollController(initialItem: _hour);
    _minuteController = FixedExtentScrollController(initialItem: _minuteIndex);
    _reported = value;
    _settled = value;
  }

  @override
  void didUpdateWidget(TimeWheel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value == _reported) return;
    final hours = _hourController;
    final minutes = _minuteController;
    _reset(widget.value);
    _generation++;
    // วงล้อเดิมยังถือ controller อยู่จนเฟรมนี้จบ
    WidgetsBinding.instance.addPostFrameCallback((_) {
      hours.dispose();
      minutes.dispose();
    });
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    super.dispose();
  }

  Duration get _value =>
      Duration(hours: _hour, minutes: _minutes[_minuteIndex]);

  void _select({int? hour, int? minuteIndex}) {
    setState(() {
      _hour = hour ?? _hour;
      _minuteIndex = minuteIndex ?? _minuteIndex;
    });
    final value = _value;
    if (value == _reported) return;
    _reported = value;
    widget.onChanged(value);
  }

  bool _onScrollEnd(ScrollEndNotification notification) {
    if (_reported != _settled) {
      _settled = _reported;
      hapticSelect(context);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxTextScale,
      child: Builder(builder: _buildWheels),
    );
  }

  Widget _buildWheels(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final center = text.displaySmall!;
    final scaler = MediaQuery.textScalerOf(context);
    final extent = math
        .max(44, scaler.scale(center.fontSize!) * (center.height ?? 1.2) + 8)
        .toDouble();
    final columnWidth = singleLineWidth(context, '00', center) + 40;

    String two(int value) => value.toString().padLeft(2, '0');

    Widget wheel({
      required String label,
      required FixedExtentScrollController controller,
      required List<int> values,
      required int selected,
      required ValueChanged<int> onSelected,
    }) {
      void step(int delta) {
        final next = selected + delta;
        if (next < 0 || next >= values.length) return;
        controller.jumpToItem(next);
      }

      return Semantics(
        container: true,
        label: label,
        value: two(values[selected]),
        increasedValue: selected + 1 < values.length
            ? two(values[selected + 1])
            : null,
        decreasedValue: selected > 0 ? two(values[selected - 1]) : null,
        onIncrease: selected + 1 < values.length ? () => step(1) : null,
        onDecrease: selected > 0 ? () => step(-1) : null,
        child: ExcludeSemantics(
          child: SizedBox(
            width: columnWidth,
            child: ListWheelScrollView(
              key: ValueKey((label, _generation)),
              controller: controller,
              itemExtent: extent,
              // แบนตามดีไซน์ ช่องห่างเท่ากัน วงล้อโค้งบีบช่องไกล ๆ เข้ามาจน
              // เลขช่องถัดไปโผล่เป็นเศษที่ขอบ (smoke ของ ticket 05)
              diameterRatio: 100,
              physics: const FixedExtentScrollPhysics(),
              onSelectedItemChanged: onSelected,
              children: [
                for (var i = 0; i < values.length; i++)
                  Center(
                    child: Text(
                      two(values[i]),
                      style: switch ((i - selected).abs()) {
                        0 => center.copyWith(color: t.ink),
                        1 => text.headlineSmall!.copyWith(color: t.ink2),
                        _ => text.headlineSmall!.copyWith(color: t.ink3),
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return NotificationListener<ScrollEndNotification>(
      onNotification: _onScrollEnd,
      child: Container(
        height: extent * _visibleItems,
        decoration: BoxDecoration(
          color: t.bg,
          borderRadius: BorderRadius.circular(radiusCard),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              left: 12,
              right: 12,
              height: extent,
              child: Container(
                decoration: BoxDecoration(
                  color: t.sunk,
                  border: Border.all(
                    color: t.accentInk(widget.accent),
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(radiusInput),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                wheel(
                  label: 'ชั่วโมง',
                  controller: _hourController,
                  values: [for (var hour = 0; hour < _hours; hour++) hour],
                  selected: _hour,
                  onSelected: (hour) => _select(hour: hour),
                ),
                ExcludeSemantics(
                  child: Text(
                    ':',
                    style: center.copyWith(color: t.accentInk(widget.accent)),
                  ),
                ),
                wheel(
                  label: 'นาที',
                  controller: _minuteController,
                  values: _minutes,
                  selected: _minuteIndex,
                  onSelected: (index) => _select(minuteIndex: index),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
