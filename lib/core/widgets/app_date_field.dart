import 'dart:async';
import 'dart:math' as math;

import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// เปิดปฏิทินของแอป คืน `null` เมื่อผู้ใช้ยกเลิก
///
/// ขยายช่วงให้ครอบ [initial] เสมอ ข้อมูลเก่าหรือที่นำเข้ามาอาจอยู่นอกช่วงปกติ
/// และ `showDatePicker` ไม่รับค่าตั้งต้นที่อยู่นอกช่วง
Future<DateTime?> pickAppDate(BuildContext context, {DateTime? initial}) {
  final now = today();
  final start = initial ?? now;
  // ปฏิทินเปลี่ยนโครงตอนหมุนจอ key นี้กันวันที่เลือกไว้หาย
  final dialogKey = GlobalKey();
  final entryMode = ValueNotifier(DatePickerEntryMode.calendar);
  return showDatePicker(
    context: context,
    initialDate: start,
    firstDate: DateTime(math.min(now.year - 5, start.year)),
    lastDate: DateTime(math.max(now.year + 10, start.year + 1)),
    locale: const Locale('th'),
    onDatePickerModeChange: (mode) => entryMode.value = mode,
    // ตารางวันกว้างคงที่ ตัวอักษรใหญ่กว่านี้เลขวันสองหลักจะถูกตัดเหลือหลักเดียว
    builder: (context, child) => MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Builder(
        builder: (context) => Theme(
          data: _fitMonthLabel(context, start.year),
          child: _ScrollWhenShort(
            entryMode: entryMode,
            child: KeyedSubtree(key: dialogKey, child: child!),
          ),
        ),
      ),
    ),
  ).whenComplete(entryMode.dispose);
}

/// จอเตี้ยกว่ากล่องปฏิทิน ให้เลื่อนทั้งกล่องแทนการบีบ
///
/// กล่องของ Material สูงคงที่ และแถววันสูงเท่า `min(48, ที่เหลือ / 7)`
/// ถ้าให้กล่องพอดีจอ 480 แถวจะเหลือราว 28px วงวันที่เลือกเล็กกว่าตัวเลข
/// และเป้าแตะก็หดตาม
class _ScrollWhenShort extends StatefulWidget {
  const _ScrollWhenShort({required this.entryMode, required this.child});

  final ValueListenable<DatePickerEntryMode> entryMode;
  final Widget child;

  /// กล่องปฏิทินรวมระยะขอบ Material คูณขนาดนี้ด้วยขนาดตัวอักษรอีกที
  /// พอไม่ถูกจอจำกัดจะสูงเกินเนื้อหา เหลือที่ว่างและต้องเลื่อนไกลกว่าที่ควร
  static const calendarExtent = 616.0;

  @override
  State<_ScrollWhenShort> createState() => _ScrollWhenShortState();
}

class _ScrollWhenShortState extends State<_ScrollWhenShort> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final short =
            MediaQuery.orientationOf(context) == Orientation.portrait &&
            constraints.maxHeight < _ScrollWhenShort.calendarExtent;
        if (!short) return widget.child;
        return Scrollbar(
          controller: _scroll,
          // ปุ่มตกลงอยู่ใต้จอตอนเปิด ต้องเห็นว่ายังมีต่อ
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _scroll,
            child: ValueListenableBuilder(
              valueListenable: widget.entryMode,
              builder: (context, mode, _) => ConstrainedBox(
                constraints: BoxConstraints(
                  // กล่องป้อนวันที่เตี้ยกว่าจอ ต้องยังอยู่กลางจอ
                  minHeight: constraints.maxHeight,
                  maxHeight: mode == DatePickerEntryMode.calendar
                      ? _ScrollWhenShort.calendarExtent
                      : double.infinity,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // แถบเลื่อนรับการแตะไว้ก่อนถึงฉากหลังของ dialog
                    // แตะนอกกล่องจึงต้องปิดเอง เหมือนจอปกติ
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        excludeFromSemantics: true,
                        onTap: () => unawaited(Navigator.maybePop(context)),
                      ),
                    ),
                    widget.child,
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// ย่อเฉพาะชื่อเดือนบนหัวปฏิทินเท่าที่จำเป็น ไม่ให้ถูกตัดเป็น "พฤศจิกายน 2…"
///
/// `DatePickerDialog` ไม่เปิดให้ปรับความกว้าง ความกว้างหักด้วยระยะของ Material
/// คือขอบจอ 32 ระยะขอบ 20 ปุ่มเลื่อนเดือน 108 ระยะปุ่ม 16 และลูกศร 24
/// ตัวอักษรยังใหญ่กว่าขนาดปกติ เพราะที่ถูกย่อคือส่วนที่ขยายเกินที่ว่าง
ThemeData _fitMonthLabel(BuildContext context, int year) {
  const dialogWidth = 360.0;
  const chrome = 168.0;
  const screenInset = 32.0;
  final theme = Theme.of(context);
  final media = MediaQuery.of(context);
  if (media.orientation == Orientation.landscape) return theme;

  final style = theme.textTheme.titleSmall!;
  final localizations = MaterialLocalizations.of(context);
  final painter = TextPainter(
    textDirection: TextDirection.ltr,
    textScaler: media.textScaler,
    maxLines: 1,
  );
  var widest = 0.0;
  for (var month = 1; month <= 12; month++) {
    painter
      ..text = TextSpan(
        text: localizations.formatMonthYear(DateTime(year, month)),
        style: style,
      )
      ..layout();
    widest = math.max(widest, painter.width);
  }
  painter.dispose();

  // เผื่อการปัดเศษ ถ้าพอดีเป๊ะ Text อาจเกินเศษพิกเซลแล้วขึ้น … อยู่ดี
  final room =
      math.min(media.size.width - screenInset, dialogWidth) - chrome - 4;
  if (widest <= room) return theme;
  return theme.copyWith(
    datePickerTheme: theme.datePickerTheme.copyWith(
      toggleButtonTextStyle: style.copyWith(
        fontSize: style.fontSize! * room / widest,
      ),
    ),
  );
}

/// วันเริ่มกับวันจบของฟอร์ม วางคู่กันเมื่อพอ ซ้อนกันเมื่อจอแคบหรือตัวอักษรใหญ่
class AppDateRangeFields extends StatelessWidget {
  const AppDateRangeFields({
    required this.start,
    required this.end,
    required this.onStartChanged,
    required this.onEndChanged,
    super.key,
  });

  final DateTime? start;
  final DateTime? end;
  final ValueChanged<DateTime?> onStartChanged;
  final ValueChanged<DateTime?> onEndChanged;

  /// แคบกว่านี้ต่อช่อง ปุ่มล้าง 48px จะกินที่จนปี พ.ศ. ถูกตัด
  static const _minFieldWidth = 150.0;
  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    final startField = SheetField(
      label: 'วันเริ่ม',
      child: AppDateField(
        value: start,
        clearable: true,
        onChanged: onStartChanged,
      ),
    );
    final endField = SheetField(
      label: 'วันจบ',
      child: AppDateField(
        value: end,
        clearable: true,
        onChanged: onEndChanged,
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final fieldWidth = (constraints.maxWidth - _gap) / 2;
        final fits =
            fieldWidth >= scaledLength(context, _minFieldWidth);
        if (!fits) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [startField, endField],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: startField),
            const SizedBox(width: _gap),
            Expanded(child: endField),
          ],
        );
      },
    );
  }
}

/// ช่องเลือกวันที่ที่แสดงผลเป็น พ.ศ.
///
/// ตัว picker ของ Material แสดงปี ค.ศ. ซึ่งยอมรับได้ใน v1 (การทำปี พ.ศ. ใน
/// picker ต้องเขียน localization delegate เอง) แต่ค่าที่เห็นในช่องและทุกที่
/// ในแอปเป็น พ.ศ. เสมอ
class AppDateField extends StatelessWidget {
  const AppDateField({
    required this.value,
    required this.onChanged,
    this.clearable = false,
    super.key,
  });

  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;

  /// ให้ล้างค่าเป็น "ไม่มีวันที่" ได้ไหม
  final bool clearable;

  Future<void> _pick(BuildContext context) async {
    final picked = await pickAppDate(context, initial: value);
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = value == null ? 'ไม่มีวันที่' : thaiFullDate(value!);
    final canClear = clearable && value != null;

    return Semantics(
      button: true,
      label: 'เลือกวันที่ ปัจจุบันคือ $text',
      child: GestureDetector(
        onTap: () => _pick(context),
        child: Container(
          height: inputControlHeight,
          padding: EdgeInsets.only(left: 13, right: canClear ? 0 : 13),
          decoration: BoxDecoration(
            color: t.inset,
            border: Border.all(color: t.line),
            borderRadius: BorderRadius.circular(radiusInput),
          ),
          child: Row(
            children: [
              // ฟอร์มวางสองช่องเคียงกัน ถ้าเก็บไอคอนไว้คู่กับปุ่มล้าง 48px
              // จอ 360 จะเหลือที่ไม่พอ ปี พ.ศ. จะถูกตัดทิ้ง
              if (!canClear) ...[
                Icon(Icons.calendar_today_outlined, size: 16, color: t.ink2),
                const SizedBox(width: 9),
              ],
              Expanded(
                // ตัวเลขวันที่อยู่ใน label ของ Semantics ข้างนอกแล้ว ถ้าไม่กัน
                // ไว้ screen reader จะอ่านวันที่ซ้ำสองรอบ
                child: ExcludeSemantics(
                  child: Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                      color: value == null ? t.ink2 : t.ink,
                    ),
                  ),
                ),
              ),
              if (canClear)
                Semantics(
                  button: true,
                  label: 'ล้างวันที่',
                  child: GestureDetector(
                    onTap: () => onChanged(null),
                    child: MinTapTarget(
                      child: ExcludeSemantics(
                        child: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: t.ink3,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
