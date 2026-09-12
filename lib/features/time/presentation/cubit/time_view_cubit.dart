import 'package:chronoshifts/core/lens.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// มุมมองย่อยของ Lens Time
enum TimeView {
  gantt('ไทม์ไลน์', timelineSubtitle),
  today('วันนี้', 'งานรายวัน'),
  agenda('นัดหมายรายวัน', 'นัดหมายรายวัน');

  const TimeView(this.label, this.subtitle);

  /// คำบนตัวสลับ
  final String label;

  /// คำบรรยายใต้หัวข้อบนหัวจอ ซึ่งเปลี่ยนตามมุมมอง
  final String subtitle;
}

/// มุมมองย่อยที่ Time เปิดอยู่
///
/// อยู่ระดับ shell เป็น lazy singleton ด้วยเหตุผลเดียวกับ `ProjectFilterCubit`:
/// หัวจอที่วาดคำบรรยายอยู่ใน `AppShell` ซึ่งอยู่เหนือหน้าของ Lens ถ้าเก็บเป็น
/// state ของหน้า Time หัวจอจะเอื้อมมาอ่านไม่ถึง
class TimeViewCubit extends Cubit<TimeView> {
  TimeViewCubit() : super(TimeView.agenda);

  void select(TimeView view) => emit(view);
}
