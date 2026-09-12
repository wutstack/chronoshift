import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:flutter/material.dart';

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
    final now = today();
    final picked = await showDatePicker(
      context: context,
      initialDate: value ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10),
      locale: const Locale('th'),
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = value == null ? 'ไม่มีวันที่' : thaiFullDate(value!);

    return Semantics(
      button: true,
      label: 'เลือกวันที่ ปัจจุบันคือ $text',
      child: GestureDetector(
        onTap: () => _pick(context),
        child: Container(
          height: inputControlHeight,
          padding: const EdgeInsets.symmetric(horizontal: 13),
          decoration: BoxDecoration(
            color: t.inset,
            border: Border.all(color: t.line),
            borderRadius: BorderRadius.circular(radiusInput),
          ),
          child: Row(
            children: [
              Icon(Icons.calendar_today_outlined, size: 16, color: t.ink2),
              const SizedBox(width: 9),
              Expanded(
                // ตัวเลขวันที่อยู่ใน label ของ Semantics ข้างนอกแล้ว ถ้าไม่กัน
                // ไว้ screen reader จะอ่านวันที่ซ้ำสองรอบ
                child: ExcludeSemantics(
                  child: Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                      color: value == null ? t.ink3 : t.ink,
                    ),
                  ),
                ),
              ),
              if (clearable && value != null)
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
