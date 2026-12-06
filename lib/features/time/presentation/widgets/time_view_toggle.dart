import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/segment_toggle.dart';
import 'package:chronoshifts/features/time/presentation/cubit/time_view_cubit.dart';
import 'package:flutter/material.dart';

/// ตัวสลับมุมมองย่อยของ Lens Time อยู่แถวของตัวเองเต็มความกว้างใต้หัวจอ
///
/// ช่องที่เลือกเป็นพื้นทึบสี Time ตาม artboard "Time · นัดหมาย" ชื่อไม่พอวาง
/// เท่ากันทุกช่องเมื่อไหร่ แถบเลื่อนแนวนอนได้ (`SegmentToggle`)
class TimeViewToggle extends StatelessWidget {
  const TimeViewToggle({
    required this.current,
    required this.onSelect,
    super.key,
  });

  final TimeView current;
  final ValueChanged<TimeView> onSelect;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
      child: SegmentToggle<TimeView>(
        values: TimeView.values,
        selected: current,
        labelOf: (view) => view.label,
        accent: timeAccent,
        onTap: (view) {
          // "วันนี้" เป็นทั้งมุมมองและทางลัดกลับมาวันปัจจุบัน จึงต้องกดซ้ำได้
          // แม้กำลังอยู่มุมมองนี้ ส่วนมุมมองอื่นไม่ต้อง emit ซ้ำ
          if (view == current && view != TimeView.today) return;
          hapticSelect(context);
          onSelect(view);
        },
      ),
    );
  }
}
