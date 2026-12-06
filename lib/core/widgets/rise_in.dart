import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/page_enter.dart';
import 'package:flutter/widgets.dart';

/// ระยะรวมของการไล่ขึ้นทีละชิ้น [slots] ชิ้น — ชิ้นแรกขึ้นเต็มใน [motionPage]
/// ชิ้นถัดไปเริ่มช้ากว่ากันทีละ [motionStagger]
Duration staggerTotal(int slots) => motionPage + motionStagger * (slots - 1);

/// ช่วงของชิ้นลำดับที่ [index] บนเส้นเวลารวมของ [parent] ที่ยาว
/// [staggerTotal] ของ [slots] ชิ้น ชิ้นที่เกิน [slots] ขึ้นพร้อมชิ้นสุดท้าย
///
/// ใช้ `drive` ไม่ใช่ `CurvedAnimation` จึงสร้างใหม่ทุกครั้งที่วาดได้โดยไม่ต้อง
/// dispose
Animation<double> staggerSlot(
  Animation<double> parent,
  int index, {
  required int slots,
}) {
  final total = staggerTotal(slots).inMicroseconds;
  final start = (motionStagger * index.clamp(0, slots - 1)).inMicroseconds;
  return parent.drive(
    CurveTween(
      curve: Interval(
        start / total,
        (start + motionPage.inMicroseconds) / total,
        curve: curvePage,
      ),
    ),
  );
}

/// จางเข้าและขยับขึ้น [PageEnter.offset] ตาม [progress] ที่วิ่งจาก 0 ถึง 1
///
/// เนื้อหาอยู่ใน semantics ตลอด screen reader ไม่ต้องรอให้จางเสร็จ
class RiseIn extends StatelessWidget {
  const RiseIn({required this.progress, required this.child, super.key});

  final Animation<double> progress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: progress,
      alwaysIncludeSemantics: true,
      child: AnimatedBuilder(
        animation: progress,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, PageEnter.offset * (1 - progress.value)),
          child: child,
        ),
        child: child,
      ),
    );
  }
}
