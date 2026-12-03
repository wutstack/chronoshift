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

  static const _shortScreen = 480.0;

  Future<void> _pick(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: value.inHours % 24,
        minute: value.inMinutes % Duration.minutesPerHour,
      ),
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            // ทั้งแอปแสดงเวลาแบบ 24 ชั่วโมง
            // แต่ภาษาไทยของ Material ตั้งต้นเป็น 12
            alwaysUse24HourFormat: true,
            // เลขบนหน้าปัดวางตำแหน่งคงที่ ตัวใหญ่กว่านี้จะทับกันจนอ่านไม่ออก
            textScaler: media.textScaler.clamp(maxScaleFactor: 1.3),
            // จอเตี้ย กล่องของ Material คำนวณความสูงติดลบจนวาดไม่ได้
            // เมื่อหักคีย์บอร์ด ยอมให้คีย์บอร์ดบังส่วนล่างแทน
            // ช่องกรอกอยู่ด้านบนอยู่แล้ว
            viewInsets: media.size.height < _shortScreen
                ? EdgeInsets.zero
                : media.viewInsets,
          ),
          child: child!,
        );
      },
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
          height: inputControlHeight,
          padding: const EdgeInsets.symmetric(horizontal: 13),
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
