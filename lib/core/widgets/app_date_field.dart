import 'package:chronoshifts/core/domain/date_range.dart';
import 'package:chronoshifts/core/domain/date_shortcut.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/app_date_picker.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:flutter/material.dart';

export 'package:chronoshifts/core/widgets/app_date_picker.dart'
    show pickAppDate;

/// วันเริ่มกับวันจบของฟอร์ม (งาน · โปรเจกต์) ใต้ป้าย "วันที่"
///
/// แตะช่องไหนก็เปิดตัวเลือกโหมดช่วงที่ตั้งช่องนั้นอยู่ ล้างทีละช่องได้
/// ฟอร์มงานมีปุ่มลัดเหนือช่องด้วย ตั้งวันที่ที่ใช้บ่อยได้ในแตะเดียวโดยไม่ต้อง
/// เปิดปฏิทิน (artboard "เพิ่มงาน")
class AppDateRangeFields extends StatelessWidget {
  const AppDateRangeFields({
    required this.start,
    required this.end,
    required this.onChanged,
    required this.pickerTitle,
    this.showShortcuts = false,
    this.accent = spaceAccent,
    super.key,
  });

  final DateTime? start;
  final DateTime? end;
  final ValueChanged<DateRangeValue> onChanged;

  /// หัวข้อของตัวเลือกวันที่ เช่น "วันที่ของงาน"
  final String pickerTitle;
  final bool showShortcuts;
  final PaletteColor accent;

  Future<void> _open(BuildContext context, DateRangeField field) async {
    final picked = await showAppDatePicker(
      context,
      mode: AppDatePickerMode.range,
      start: start,
      end: end,
      field: field,
      clearable: true,
      title: pickerTitle,
      accent: accent,
    );
    if (picked != null) onChanged(picked);
  }

  void _clear(DateRangeField field) => onChanged(
    field == DateRangeField.start
        ? (start: null, end: end)
        : (start: start, end: null),
  );

  @override
  Widget build(BuildContext context) {
    final now = today();

    return SheetField(
      label: 'วันที่',
      hint: 'ไม่บังคับ',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showShortcuts) ...[
            DateShortcutChips(
              shortcuts: DateShortcut.values,
              value: (start: start, end: end),
              today: now,
              accent: accent,
              onSelected: onChanged,
              onClear: () => onChanged((start: null, end: null)),
            ),
            const SizedBox(height: 6),
          ],
          DateRangeTiles(
            start: start,
            end: end,
            today: now,
            accent: accent,
            onTap: (field) => _open(context, field),
            onClear: _clear,
          ),
        ],
      ),
    );
  }
}

/// ช่องเลือกวันเดียวที่แสดงผลเป็น พ.ศ. เปิดตัวเลือกวันที่ของแอปโหมดวันเดียว
///
/// ฟอร์มนัดและฟอร์ม Subscription ยังใช้ช่องนี้จนกว่าจะย้ายมาโครงใหม่
/// (ticket 05, 11)
class AppDateField extends StatelessWidget {
  const AppDateField({
    required this.value,
    required this.onChanged,
    this.clearable = false,
    this.pickerTitle = 'เลือกวันที่',
    this.accent = spaceAccent,
    super.key,
  });

  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;

  /// ให้ล้างค่าเป็น "ไม่มีวันที่" ได้ไหม
  final bool clearable;
  final String pickerTitle;
  final PaletteColor accent;

  Future<void> _pick(BuildContext context) async {
    final picked = await showAppDatePicker(
      context,
      mode: AppDatePickerMode.single,
      start: value,
      clearable: clearable,
      title: pickerTitle,
      accent: accent,
    );
    if (picked != null) onChanged(picked.start);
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
            borderRadius: BorderRadius.circular(radiusInput),
          ),
          // ขอบวาดทับด้านบน ไม่กินความสูงข้างใน ปุ่มล้างยังได้เป้าแตะ 48 เต็ม
          foregroundDecoration: BoxDecoration(
            border: Border.all(color: t.line, width: 1.5),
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
