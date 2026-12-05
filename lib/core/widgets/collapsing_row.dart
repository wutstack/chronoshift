import 'dart:math' as math;

import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:flutter/widgets.dart';

/// แถวที่ผู้ใช้เพิ่งติ๊กเสร็จจนหลุดจากรายการแล้ว แต่ยังค้างอยู่ที่ตำแหน่งเดิม
/// ให้เห็นเครื่องหมายถูก [motionCollapseHold] แล้วค่อยยุบลง [motionCollapse]
///
/// Today และ Space ใช้ตัวเดียวกัน ติ๊กงานจากหน้าไหนก็ต้องหายแบบเดียวกัน
/// ผู้ใช้ที่ตั้งลดการเคลื่อนไหวไม่มีแถวค้าง จอจึงไม่ต้องสร้างตัวนี้
class LeavingRow<T> {
  LeavingRow({
    required this.item,
    required this.index,
    required TickerProvider vsync,
    required Duration hold,
    required Duration collapse,
  }) : controller = AnimationController(
         vsync: vsync,
         duration: hold + collapse,
       ) {
    _curve = CurvedAnimation(
      parent: controller,
      // ค้างเต็มแถวจนครบ hold แล้วค่อยยุบ
      curve: Interval(
        hold.inMicroseconds / (hold + collapse).inMicroseconds,
        1,
        curve: curveCollapse,
      ),
    );
    sizeFactor = ReverseAnimation(_curve);
  }

  /// ข้อมูลของแถวตอนที่หลุดออกไป ใช้วาดแถวเดิมต่อระหว่างค้างและยุบ
  final T item;

  /// ตำแหน่งเดิมในรายการ แถวที่ค้างอยู่จึงไม่กระโดดไปที่อื่น
  final int index;

  final AnimationController controller;
  late final CurvedAnimation _curve;

  /// 1 = สูงเต็มแถว ลดลงเป็น 0 เมื่อยุบเสร็จ
  late final Animation<double> sizeFactor;

  void dispose() {
    _curve.dispose();
    controller.dispose();
  }
}

/// ห่อแถวทุกแถวของรายการด้วยโครงเดียวกัน ไม่ว่าจะกำลังยุบหรือไม่
///
/// ชนิดวิดเจ็ตเหมือนกันทุกแถว element เดิมจึงถูกใช้ต่อตอนแถวเริ่มค้าง
/// ช่องติ๊กข้างในเลยเด้งจากยังไม่ติ๊กไปติ๊กแล้วได้จริง ระยะห่างหรือเส้นคั่น
/// ที่อยู่ใน [child] ยุบไปพร้อมแถว แถวที่หายจึงไม่ทิ้งช่องว่างไว้
class CollapsingRow extends StatelessWidget {
  const CollapsingRow({
    required this.sizeFactor,
    required this.interactive,
    required this.child,
    super.key,
  });

  /// แถวปกติที่ไม่ได้กำลังยุบ
  static const shown = AlwaysStoppedAnimation<double>(1);

  final Animation<double> sizeFactor;

  /// แถวที่กำลังยุบแตะไม่ได้ และ screen reader ไม่อ่าน เพราะงานเสร็จไปแล้ว
  final bool interactive;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !interactive,
      child: ExcludeSemantics(
        excluding: !interactive,
        // ตัดขอบเฉพาะตอนยุบ แถวปกติต้องไม่ตัด ไม่งั้นเงาการ์ดในธีมสว่างถูกตัด
        // เป็นแถบเหลี่ยมใต้การ์ด (SizeTransition ตัดขอบเสมอ จึงไม่ใช้)
        // (docs/troubleshooting/card-shadow-clipped-by-size-transition.md)
        child: ClipRect(
          clipBehavior: interactive ? Clip.none : Clip.hardEdge,
          child: AnimatedBuilder(
            animation: sizeFactor,
            builder: (context, child) => Align(
              alignment: Alignment.topLeft,
              heightFactor: math.max(sizeFactor.value, 0),
              child: child,
            ),
            child: FadeTransition(opacity: sizeFactor, child: child),
          ),
        ),
      ),
    );
  }
}
