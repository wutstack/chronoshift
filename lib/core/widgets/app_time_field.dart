import 'package:chronoshifts/core/domain/day_time.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

/// ช่องเลือกเวลาในวัน หน้าตาเดียวกับ `AppDateField`
///
/// รับ/คืนค่าเป็น [Duration] ตามชนิดที่ชั้น domain ใช้ ส่วน `TimeOfDay` ถูกจำกัด
/// ให้อยู่แค่ในเมธอดนี้ เพราะมันเป็นของ Flutter ที่ห้ามรั่วออกไปจากชั้นแสดงผล
class AppTimeField extends StatelessWidget {
  const AppTimeField({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final Duration value;
  final ValueChanged<Duration> onChanged;

  Future<void> _pick(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: value.inHours % 24,
        minute: value.inMinutes % Duration.minutesPerHour,
      ),
    );
    if (picked != null) {
      onChanged(Duration(hours: picked.hour, minutes: picked.minute));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = formatDayTime(value);

    return Semantics(
      button: true,
      label: 'เลือกเวลา ปัจจุบันคือ $text',
      child: GestureDetector(
        onTap: () => _pick(context),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          decoration: BoxDecoration(
            color: t.inset,
            border: Border.all(color: t.line),
            borderRadius: BorderRadius.circular(radiusInput),
          ),
          child: Row(
            children: [
              Icon(Icons.schedule_rounded, size: 16, color: t.ink2),
              const SizedBox(width: 9),
              Expanded(
                child: ExcludeSemantics(
                  child: Text(
                    text,
                    style: Theme.of(context).textTheme.bodyMedium,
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
