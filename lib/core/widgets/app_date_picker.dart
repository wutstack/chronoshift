import 'dart:math' as math;

import 'package:chronoshifts/core/domain/calendar_month.dart';
import 'package:chronoshifts/core/domain/date_range.dart';
import 'package:chronoshifts/core/domain/date_shortcut.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/dashed_border.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:flutter/material.dart';

/// ตัวเลือกวันที่เลือกวันเดียว หรือเลือกช่วงวันเริ่ม–วันจบในปฏิทินเดียว
enum AppDatePickerMode { single, range }

/// เปิดตัวเลือกวันที่ของแอป (แทน `showDatePicker` ของ Material — ADR-0009)
///
/// คืน `null` เมื่อผู้ใช้ปิดโดยไม่เลือก ปุ่ม "ยังไม่กำหนดวันที่" (มีเมื่อ
/// [clearable]) คืนค่าว่างทั้งคู่ โหมดวันเดียววันที่อยู่ที่ `start`
Future<DateRangeValue?> showAppDatePicker(
  BuildContext context, {
  required AppDatePickerMode mode,
  DateTime? start,
  DateTime? end,
  DateRangeField field = DateRangeField.start,
  bool clearable = false,
  String title = 'เลือกวันที่',
  PaletteColor accent = spaceAccent,
}) => showAppSheet<DateRangeValue>(
  context: context,
  builder: (_) => AppDatePickerSheet(
    mode: mode,
    start: start,
    end: end,
    field: field,
    clearable: clearable,
    title: title,
    accent: accent,
  ),
);

/// ชื่อบนปุ่มลัด
String dateShortcutLabel(DateShortcut shortcut) => switch (shortcut) {
  DateShortcut.today => 'วันนี้',
  DateShortcut.tomorrow => 'พรุ่งนี้',
  DateShortcut.thisWeekend => 'สุดสัปดาห์นี้',
  DateShortcut.nextWeek => 'สัปดาห์หน้า',
};

/// ข้อความบนจอและสำหรับ screen reader ของช่องวันเริ่ม/วันจบ
String dateFieldLabel(DateRangeField field) => switch (field) {
  DateRangeField.start => 'วันเริ่ม',
  DateRangeField.end => 'วันจบ',
};

const _noDate = 'ยังไม่กำหนดวันที่';

/// เนื้อของตัวเลือกวันที่ แยกจาก [showAppDatePicker] ให้เทสต์วางตรง ๆ ได้
class AppDatePickerSheet extends StatefulWidget {
  const AppDatePickerSheet({
    required this.mode,
    this.start,
    this.end,
    this.field = DateRangeField.start,
    this.clearable = false,
    this.title = 'เลือกวันที่',
    this.accent = spaceAccent,
    this.today,
    super.key,
  });

  final AppDatePickerMode mode;
  final DateTime? start;
  final DateTime? end;

  /// ช่องที่ตั้งค่าอยู่ตอนเปิด เช่น แตะช่องวันจบในฟอร์มมา (โหมดช่วงเท่านั้น)
  final DateRangeField field;
  final bool clearable;
  final String title;
  final PaletteColor accent;

  /// `null` = วันนี้จริง เทสต์ส่งวันที่ตายตัวมา
  final DateTime? today;

  @override
  State<AppDatePickerSheet> createState() => _AppDatePickerSheetState();
}

class _AppDatePickerSheetState extends State<AppDatePickerSheet> {
  late DateTime? _start = _day(widget.start);
  late DateTime? _end = _isRange ? _day(widget.end) : null;
  late DateRangeField _field = widget.field;
  late DateTime _month = _monthOf(_initialDay());

  bool get _isRange => widget.mode == AppDatePickerMode.range;

  /// อ่านใหม่ทุกครั้ง ตัวเลือกอาจเปิดค้างข้ามเที่ยงคืน
  DateTime get _today => widget.today ?? today();

  static DateTime? _day(DateTime? value) =>
      value == null ? null : dateOnly(value);

  static DateTime _monthOf(DateTime day) => DateTime(day.year, day.month);

  DateTime _initialDay() {
    final active = _field == DateRangeField.end ? _end : _start;
    return active ?? _start ?? _end ?? _today;
  }

  DateRangeValue get _value => (start: _start, end: _end);

  void _pickDay(DateTime day) {
    hapticSelect(context);
    if (!_isRange) {
      setState(() => _start = day);
      return;
    }
    final result = pickRangeDay(_value, field: _field, day: day);
    if (result == null) return;
    setState(() {
      _start = result.value.start;
      _end = result.value.end;
      _field = result.next;
    });
  }

  void _applyShortcut(DateRangeValue range) {
    setState(() {
      _start = range.start;
      if (_isRange) {
        _end = range.end;
        _field = DateRangeField.end;
      }
      _month = _monthOf(range.start!);
    });
  }

  void _selectField(DateRangeField field) {
    final day = field == DateRangeField.start ? _start : _end;
    setState(() {
      _field = field;
      if (day != null) _month = _monthOf(day);
    });
  }

  void _clearField(DateRangeField field) {
    setState(() {
      if (field == DateRangeField.start) {
        _start = null;
      } else {
        _end = null;
      }
      _field = field;
    });
  }

  void _shiftMonth(int months) {
    hapticSelect(context);
    setState(() => _month = addMonths(_month, months));
  }

  /// ใส่ปี พ.ศ. ให้วันที่ไม่ใช่ปีนี้ แบบเดียวกับช่องวันเริ่ม/วันจบ
  /// ปีอยู่บนหัวเดือนก็จริง แต่หัวเดือนบอกแค่เดือนที่กำลังดู ไม่ใช่วันที่เลือก
  String? get _confirmLabel {
    final dates = thaiRangeOfYear(_start, _end, today: _today);
    if (dates == null) return null;
    if (_isRange && _end == null) return 'ใช้วันเริ่ม $dates';
    if (_isRange && _start == null) return 'ใช้วันจบ $dates';
    return 'ใช้ $dates';
  }

  bool get _confirmShowsYear =>
      [_start, _end].any((day) => day != null && day.year != _today.year);

  @override
  Widget build(BuildContext context) {
    final today = _today;
    final navigator = Navigator.of(context);

    return SheetShell(
      title: widget.title,
      accent: widget.accent,
      closable: true,
      bottomBar: _PickerBar(
        confirmLabel: _confirmLabel,
        confirmShowsYear: _confirmShowsYear,
        accent: widget.accent,
        onConfirm: () => navigator.pop<DateRangeValue>(_value),
        onClear: widget.clearable
            ? () => navigator.pop<DateRangeValue>((start: null, end: null))
            : null,
      ),
      children: [
        if (_isRange) ...[
          DateRangeTiles(
            start: _start,
            end: _end,
            today: today,
            active: _field,
            accent: widget.accent,
            onTap: _selectField,
            onClear: widget.clearable ? _clearField : null,
          ),
          const SizedBox(height: 10),
        ],
        DateShortcutChips(
          shortcuts: _isRange ? DateShortcut.values : singleDayShortcuts,
          value: _value,
          single: !_isRange,
          today: today,
          accent: widget.accent,
          onSelected: _applyShortcut,
        ),
        const SizedBox(height: 6),
        // ตารางวันกว้างคงที่ 7 ช่อง ตัวอักษรใหญ่กว่านี้เลขวันสองหลักจะล้นวง
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: _calendarMaxScale,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _MonthHeader(
                month: _month,
                onPrevious: () => _shiftMonth(-1),
                onNext: () => _shiftMonth(1),
              ),
              const SizedBox(height: 6),
              _MonthGrid(
                month: _month,
                today: today,
                value: _value,
                range: _isRange,
                field: _field,
                accent: widget.accent,
                onPick: _pickDay,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

const _calendarMaxScale = 1.3;

/// ปุ่มลัด แตะแล้วได้ช่วงวันของปุ่มนั้นทันที
/// ปุ่มที่ตรงกับค่าปัจจุบันเป็นสีของชนิด
class DateShortcutChips extends StatelessWidget {
  const DateShortcutChips({
    required this.shortcuts,
    required this.value,
    required this.today,
    required this.onSelected,
    this.single = false,
    this.onClear,
    this.accent = spaceAccent,
    super.key,
  });

  final List<DateShortcut> shortcuts;
  final DateRangeValue value;
  final DateTime today;
  final ValueChanged<DateRangeValue> onSelected;

  /// โหมดวันเดียว เทียบแค่ `start`
  final bool single;

  /// มีชิป "ยังไม่กำหนดวันที่" ต่อท้าย `null` = ช่องนี้ว่างไม่ได้
  final VoidCallback? onClear;
  final PaletteColor accent;

  bool _matches(DateRangeValue range) =>
      value.start == range.start && (single || value.end == range.end);

  @override
  Widget build(BuildContext context) {
    final clear = onClear;

    return Wrap(
      spacing: 8,
      children: [
        for (final shortcut in shortcuts)
          Builder(
            builder: (context) {
              final range = shortcutRange(shortcut, today: today);
              final label = dateShortcutLabel(shortcut);
              return _Chip(
                label: label,
                // บอกวันที่ที่จะได้ ไม่ต้องเดาว่าสุดสัปดาห์คือวันไหน
                semanticsLabel: '$label ${thaiRange(range.start, range.end)}',
                selected: _matches(range),
                accent: accent,
                onTap: () => onSelected(range),
              );
            },
          ),
        if (clear != null)
          _Chip(
            label: _noDate,
            semanticsLabel: _noDate,
            selected: value.start == null && value.end == null,
            accent: accent,
            onTap: clear,
          ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.semanticsLabel,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final String semanticsLabel;
  final bool selected;
  final PaletteColor accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = Theme.of(context).textTheme.labelLarge!.copyWith(
      color: selected ? t.inkOnAccent : t.ink,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
    );

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: semanticsLabel,
      child: GestureDetector(
        onTap: () {
          hapticSelect(context);
          onTap();
        },
        child: MinTapTarget(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? accent.hex : t.sunk,
              borderRadius: BorderRadius.circular(radiusChip),
            ),
            child: ExcludeSemantics(child: Text(label, style: style)),
          ),
        ),
      ),
    );
  }
}

/// ช่องวันเริ่มกับวันจบวางคู่กัน มีจำนวนวันคั่นกลางเมื่อมีครบทั้งคู่
///
/// ใช้ทั้งในฟอร์มและบนหัวตัวเลือกวันที่ ในตัวเลือก [active] คือช่องที่วันที่ใน
/// ปฏิทินจะไปลง ขอบหนาสีของชนิด ในฟอร์มไม่มีช่องที่กำลังตั้ง
class DateRangeTiles extends StatelessWidget {
  const DateRangeTiles({
    required this.start,
    required this.end,
    required this.today,
    required this.onTap,
    this.onClear,
    this.active,
    this.accent = spaceAccent,
    super.key,
  });

  final DateTime? start;
  final DateTime? end;
  final DateTime today;
  final ValueChanged<DateRangeField> onTap;

  /// `null` = ล้างไม่ได้
  final ValueChanged<DateRangeField>? onClear;
  final DateRangeField? active;
  final PaletteColor accent;

  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final first = start;
    final last = end;
    final days = first != null && last != null && !last.isBefore(first)
        ? daysInRange(first, last)
        : null;

    final note = days == null ? null : '$days วัน';

    return LayoutBuilder(
      builder: (context, constraints) {
        double needed(
          DateRangeField field,
          DateTime? date, {
          required bool weekday,
          String? note,
        }) {
          final value = date == null
              ? singleLineWidth(context, _noDate, text.bodyMedium!)
              : singleLineWidth(
                  context,
                  _DateTile.dateText(date, today: today, weekday: weekday),
                  text.titleSmall!,
                );
          final label = singleLineWidth(
            context,
            _DateTile.titleOf(field, note),
            _DateTile.labelStyle(context, active: true),
          );
          final canClear = onClear != null && date != null;
          return _DateTile.padding +
              (canClear ? _DateTile.clearWidth : _DateTile.padding) +
              4 +
              math.max(value, label);
        }

        bool fits(double between, {required bool weekday, String? endNote}) {
          final half = (constraints.maxWidth - between) / 2;
          return half >=
                  needed(DateRangeField.start, first, weekday: weekday) &&
              half >=
                  needed(
                    DateRangeField.end,
                    last,
                    weekday: weekday,
                    note: endNote,
                  );
        }

        final pillWidth = note == null
            ? 0.0
            : singleLineWidth(context, note, _DaysPill.style(context)) +
                  _DaysPill.padding * 2 +
                  _gap * 2;

        Widget tile(
          DateRangeField field,
          DateTime? date, {
          bool weekday = true,
          String? note,
        }) => _DateTile(
          field: field,
          date: date,
          today: today,
          weekday: weekday,
          note: note,
          active: active == field,
          accent: accent,
          onTap: () => onTap(field),
          onClear: onClear == null || date == null
              ? null
              : () => onClear!(field),
        );

        // วางคู่กันพร้อมจำนวนวันคั่นกลางตามดีไซน์
        if (days != null && fits(pillWidth, weekday: true)) {
          return Row(
            children: [
              Expanded(child: tile(DateRangeField.start, first)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: _gap),
                child: _DaysPill(days: days),
              ),
              Expanded(child: tile(DateRangeField.end, last)),
            ],
          );
        }
        // ไม่พอให้คั่นกลาง จำนวนวันย้ายไปต่อท้ายชื่อช่องวันจบ ยังไม่พออีก
        // ตัดชื่อวันออก ("30 พ.ย.") ช่องยังวางคู่กันได้บนจอ 320 ส่วน screen
        // reader ยังได้วันที่เต็มจากป้ายของช่อง
        for (final weekday in [true, false]) {
          if (fits(_gap, weekday: weekday, endNote: note)) {
            return Row(
              children: [
                Expanded(
                  child: tile(DateRangeField.start, first, weekday: weekday),
                ),
                const SizedBox(width: _gap),
                Expanded(
                  child: tile(
                    DateRangeField.end,
                    last,
                    weekday: weekday,
                    note: note,
                  ),
                ),
              ],
            );
          }
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            tile(DateRangeField.start, first),
            const SizedBox(height: _gap),
            tile(DateRangeField.end, last, note: note),
          ],
        );
      },
    );
  }
}

class _DaysPill extends StatelessWidget {
  const _DaysPill({required this.days});

  final int days;

  static const padding = 8.0;

  static TextStyle style(BuildContext context) => Theme.of(
    context,
  ).textTheme.bodySmall!.copyWith(fontWeight: FontWeight.w600);

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      label: 'รวม $days วัน',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: padding, vertical: 4),
          decoration: BoxDecoration(
            color: t.sunk,
            borderRadius: BorderRadius.circular(radiusChip),
          ),
          child: Text(
            '$days วัน',
            style: style(context).copyWith(color: t.ink2),
          ),
        ),
      ),
    );
  }
}

class _DateTile extends StatelessWidget {
  const _DateTile({
    required this.field,
    required this.date,
    required this.today,
    required this.active,
    required this.accent,
    required this.onTap,
    required this.onClear,
    this.weekday = true,
    this.note,
  });

  final DateRangeField field;
  final DateTime? date;
  final DateTime today;

  /// แสดงชื่อวันหน้าวันที่ไหม ช่องแคบตัดออกได้
  final bool weekday;
  final bool active;
  final PaletteColor accent;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  /// ข้อความต่อท้ายชื่อช่อง เช่น จำนวนวันของช่วงตอนช่องซ้อนกัน
  final String? note;

  static const padding = 14.0;

  /// ปุ่มล้างกว้างเท่าเป้าแตะ 48 แทนที่ระยะขอบขวาของช่อง
  static const clearWidth = 48.0;

  static String dateText(
    DateTime date, {
    required DateTime today,
    required bool weekday,
  }) => weekday
      ? thaiWeekdayDate(date, today: today)
      : thaiDayOfYear(date, today: today);

  static String titleOf(DateRangeField field, String? note) {
    final name = dateFieldLabel(field);
    return note == null ? name : '$name · $note';
  }

  static TextStyle labelStyle(BuildContext context, {required bool active}) =>
      Theme.of(context).textTheme.bodySmall!.copyWith(
        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
      );

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final value = date;
    final name = dateFieldLabel(field);
    final title = titleOf(field, note);
    final empty = value == null;
    // ช่องว่างที่ไม่ได้กำลังตั้งเป็นเส้นประ บอกว่ายังไม่มีค่าโดยไม่ต้องอ่าน
    final dashed = empty && !active;
    final clear = onClear;

    final body = Semantics(
      container: true,
      button: true,
      selected: active ? true : null,
      label: [
        title,
        if (value == null) _noDate else thaiSpokenDate(value),
      ].join(' '),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          hapticSelect(context);
          onTap();
        },
        child: ExcludeSemantics(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              padding,
              10,
              clear == null ? padding : 0,
              10,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: labelStyle(
                    context,
                    active: active,
                  ).copyWith(color: active ? t.accentInk(accent) : t.ink2),
                ),
                const SizedBox(height: 2),
                if (value == null)
                  Text(_noDate, style: text.bodyMedium!.copyWith(color: t.ink2))
                else
                  Text(
                    dateText(value, today: today, weekday: weekday),
                    style: text.titleSmall,
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    final content = Row(
      children: [
        Expanded(child: body),
        if (clear != null)
          SizedBox(
            width: clearWidth,
            child: SheetClearButton(label: 'ล้าง$name', onTap: clear),
          ),
      ],
    );

    final box = Container(
      constraints: const BoxConstraints(minHeight: inputControlHeight + 14),
      decoration: BoxDecoration(
        color: dashed ? null : t.inset,
        border: dashed
            ? null
            : Border.all(
                color: active ? t.accentInk(accent) : t.line,
                width: active ? 2 : 1.5,
              ),
        borderRadius: BorderRadius.circular(radiusInput),
      ),
      child: content,
    );

    if (!dashed) return box;
    return DashedBorder(
      color: t.controlBorder,
      radius: radiusInput,
      child: box,
    );
  }
}

/// หัวปฏิทิน: เดือนและปี พ.ศ. กับปุ่มเปลี่ยนเดือน
class _MonthHeader extends StatelessWidget {
  const _MonthHeader({
    required this.month,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime month;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            // เปลี่ยนเดือนแล้ว screen reader อ่านเดือนใหม่ให้เอง
            liveRegion: true,
            // ย่อเฉพาะเท่าที่จำเป็น ไม่ให้ "พฤศจิกายน 2569" หักปีลงบรรทัดใหม่
            // หรือถูกตัดบนจอ 320 ตัวอักษร 1.3 เท่า
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                thaiMonthYear(month),
                maxLines: 1,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
          ),
        ),
        _RoundButton(
          icon: Icons.chevron_left_rounded,
          label: 'เดือนก่อนหน้า',
          onTap: onPrevious,
        ),
        const SizedBox(width: 4),
        _RoundButton(
          icon: Icons.chevron_right_rounded,
          label: 'เดือนถัดไป',
          onTap: onNext,
        ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      container: true,
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: MinTapTarget(
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(shape: BoxShape.circle, color: t.sunk),
            child: ExcludeSemantics(child: Icon(icon, size: 22, color: t.ink)),
          ),
        ),
      ),
    );
  }
}

/// ตารางวันของเดือน 7 คอลัมน์เริ่มวันจันทร์
class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.today,
    required this.value,
    required this.range,
    required this.field,
    required this.accent,
    required this.onPick,
  });

  final DateTime month;
  final DateTime today;
  final DateRangeValue value;
  final bool range;
  final DateRangeField field;
  final PaletteColor accent;
  final ValueChanged<DateTime> onPick;

  /// แถวสูงพอเป็นเป้าแตะ ไม่บีบตามความสูงจอ จอเตี้ยเลื่อนทั้ง sheet แทน
  /// (docs/troubleshooting/date-picker-short-screen.md)
  static const rowHeight = 46.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final days = monthGrid(month);
    final weekdayStyle = Theme.of(
      context,
    ).textTheme.bodySmall!.copyWith(color: t.ink3, fontWeight: FontWeight.w600);

    return LayoutBuilder(
      builder: (context, constraints) {
        final circle = math.min(40, constraints.maxWidth / 7 - 2).toDouble();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ชื่อวันอยู่ในป้ายของแต่ละวันแล้ว หัวคอลัมน์ไม่ต้องอ่านซ้ำ
            ExcludeSemantics(
              child: Row(
                children: [
                  for (var column = 0; column < 7; column++)
                    Expanded(
                      child: Text(
                        thaiWeekdayNarrow(addDays(_monday(days), column)),
                        textAlign: TextAlign.center,
                        style: weekdayStyle,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: days.length,
              // ช่องว่างก่อนวันที่ 1 ไม่ใช่รายการ TalkBack ต้องนับแค่วัน
              // ของเดือน ("In list. 31 items") และลำดับเท่ากับวันที่
              addSemanticIndexes: false,
              semanticChildCount: days.whereType<DateTime>().length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisExtent: rowHeight,
              ),
              itemBuilder: (context, index) {
                final day = days[index];
                if (day == null) return const SizedBox.shrink();
                return _DayCell(
                  day: day,
                  column: index % 7,
                  circle: circle,
                  today: today,
                  value: value,
                  range: range,
                  enabled:
                      !range ||
                      field == DateRangeField.start ||
                      canBeEnd(day, start: value.start),
                  accent: accent,
                  onTap: () => onPick(day),
                );
              },
            ),
          ],
        );
      },
    );
  }

  /// วันจันทร์ของแถวแรก ใช้หาชื่อหัวคอลัมน์ (ช่องว่างไม่มีวันที่ให้อ่าน)
  static DateTime _monday(List<DateTime?> days) {
    final first = days.firstWhere((day) => day != null)!;
    return addDays(first, 1 - first.weekday);
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.column,
    required this.circle,
    required this.today,
    required this.value,
    required this.range,
    required this.enabled,
    required this.accent,
    required this.onTap,
  });

  final DateTime day;
  final int column;
  final double circle;
  final DateTime today;
  final DateRangeValue value;
  final bool range;
  final bool enabled;
  final PaletteColor accent;
  final VoidCallback onTap;

  static const _bandInset = 3.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final start = value.start;
    final end = value.end;
    final isStart = day == start;
    final isEnd = range && day == end;
    final selected = isStart || isEnd;
    final isToday = day == today;
    final hasBand =
        range &&
        start != null &&
        end != null &&
        start != end &&
        !day.isBefore(start) &&
        !day.isAfter(end);
    final between = hasBand && !selected;
    final lastOfMonth = addDays(day, 1).month != day.month;
    final roundLeft = isStart || column == 0 || day.day == 1;
    final roundRight = isEnd || column == 6 || lastOfMonth;
    const bandRadius = Radius.circular(
      (_MonthGrid.rowHeight - _bandInset * 2) / 2,
    );

    final numberStyle = Theme.of(context).textTheme.titleSmall!.copyWith(
      color: selected
          ? t.inkOnAccent
          : enabled
          ? t.ink
          : t.ink3,
      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
      height: 1.1,
    );

    final label = [
      thaiSpokenDate(day),
      if (isStart && isEnd)
        'วันเริ่มและวันจบ'
      else if (isStart && range)
        'วันเริ่ม'
      else if (isEnd)
        'วันจบ',
      if (between) 'อยู่ในช่วงที่เลือก',
      if (isToday) 'วันนี้',
      if (!enabled) 'มาก่อนวันเริ่ม',
    ].join(' ');

    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      selected: selected,
      label: label,
      // ลำดับในรายการเท่ากับวันที่ ช่องว่างก่อนวันที่ 1 ไม่นับ
      child: IndexedSemantics(
        index: day.day - 1,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? onTap : null,
          child: ExcludeSemantics(
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (hasBand)
                  Positioned(
                    top: _bandInset,
                    bottom: _bandInset,
                    left: 0,
                    right: 0,
                    child: FractionallySizedBox(
                      alignment: isStart
                          ? Alignment.centerRight
                          : isEnd
                          ? Alignment.centerLeft
                          : Alignment.center,
                      widthFactor: isStart || isEnd ? 0.5 : 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: t.rangeBandOf(accent),
                          borderRadius: BorderRadius.horizontal(
                            left: roundLeft && !isStart
                                ? bandRadius
                                : Radius.zero,
                            right: roundRight && !isEnd
                                ? bandRadius
                                : Radius.zero,
                          ),
                        ),
                      ),
                    ),
                  ),
                Container(
                  width: circle,
                  height: circle,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? accent.hex : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('${day.day}', style: numberStyle),
                      if (isToday)
                        Container(
                          width: 5,
                          height: 5,
                          margin: const EdgeInsets.only(top: 1),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: selected
                                ? t.inkOnAccent
                                : t.accentInk(todayAccent),
                          ),
                        ),
                    ],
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

/// แถบปุ่มล่างของตัวเลือก: "ยังไม่กำหนดวันที่" (ถ้าว่างได้) กับปุ่มยืนยัน
///
/// วางคู่กันเมื่อคำบนปุ่มพอบรรทัดเดียว ไม่พอก็ซ้อนกัน ไม่ย่อคำจนอ่านยาก
class _PickerBar extends StatelessWidget {
  const _PickerBar({
    required this.confirmLabel,
    required this.confirmShowsYear,
    required this.accent,
    required this.onConfirm,
    required this.onClear,
  });

  /// `null` = ยังไม่ได้เลือกวัน ปุ่มยืนยันกดไม่ได้
  final String? confirmLabel;

  /// คำยืนยันมีปี พ.ศ. (วันที่อยู่ปีอื่น)
  final bool confirmShowsYear;
  final PaletteColor accent;
  final VoidCallback onConfirm;
  final VoidCallback? onClear;

  static const _gap = 10.0;
  static const _labelPadding = 32.0;

  /// คำยืนยันที่ยาวที่สุดของปีเดียว วัดกับตัวนี้ด้วยปุ่มจะไม่สลับไปมาระหว่าง
  /// คู่กันกับซ้อนกันตอนผู้ใช้แตะวันในปีเดียวกัน ช่วงข้ามปีที่มีปีสองฝั่ง
  /// ยาวกว่านี้ ปุ่มวัดกับคำจริงแทน
  static const _longestConfirm = 'ใช้ 30 พ.ย. – 31 ธ.ค.';
  static const _longestConfirmWithYear = 'ใช้ 30 พ.ย. – 31 ธ.ค. 2570';

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final label = confirmLabel;
    final clear = onClear;

    final confirm = _BarButton(
      label: label ?? 'เลือกวันที่',
      style: text.titleSmall!,
      fill: label == null ? t.sunk : accent.hex,
      ink: label == null ? t.ink3 : t.inkOnAccent,
      enabled: label != null,
      onTap: onConfirm,
    );

    return sheetBarTextScale(
      child: Padding(
        padding: EdgeInsets.fromLTRB(18, 8, 18, sheetBarBottomInset(context)),
        child: clear == null
            ? confirm
            : LayoutBuilder(
                builder: (context, constraints) {
                  final secondary = _BarButton(
                    label: _noDate,
                    style: text.bodyLarge!,
                    fill: t.sunk,
                    ink: t.ink,
                    enabled: true,
                    onTap: clear,
                  );
                  final secondaryWidth =
                      singleLineWidth(context, _noDate, text.bodyLarge!) +
                      _labelPadding;
                  final confirmWidth =
                      math.max(
                        singleLineWidth(context, label ?? '', text.titleSmall!),
                        singleLineWidth(
                          context,
                          confirmShowsYear
                              ? _longestConfirmWithYear
                              : _longestConfirm,
                          text.titleSmall!,
                        ),
                      ) +
                      _labelPadding;
                  // แบ่งความกว้างตามคำบนปุ่ม ที่เหลือแบ่งตามสัดส่วนเดียวกัน
                  if (secondaryWidth + _gap + confirmWidth <=
                      constraints.maxWidth) {
                    return Row(
                      children: [
                        Expanded(
                          flex: secondaryWidth.round(),
                          child: secondary,
                        ),
                        const SizedBox(width: _gap),
                        Expanded(flex: confirmWidth.round(), child: confirm),
                      ],
                    );
                  }
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [secondary, const SizedBox(height: 8), confirm],
                  );
                },
              ),
      ),
    );
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.label,
    required this.style,
    required this.fill,
    required this.ink,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final TextStyle style;
  final Color fill;
  final Color ink;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: label,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          constraints: const BoxConstraints(minHeight: primaryButtonHeight),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(radiusButton),
          ),
          child: ExcludeSemantics(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, style: style.copyWith(color: ink)),
            ),
          ),
        ),
      ),
    );
  }
}

/// เปิดตัวเลือกวันเดียวที่ว่างไม่ได้ เช่น วันของนัดหรือวันที่บนหัวมุมมองวัน
/// คืน `null` เมื่อผู้ใช้ปิดโดยไม่เลือก
Future<DateTime?> pickAppDate(
  BuildContext context, {
  DateTime? initial,
  String title = 'เลือกวันที่',
  PaletteColor accent = spaceAccent,
}) async {
  final picked = await showAppDatePicker(
    context,
    mode: AppDatePickerMode.single,
    start: initial,
    title: title,
    accent: accent,
  );
  return picked?.start;
}
