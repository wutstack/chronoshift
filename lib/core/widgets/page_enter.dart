import 'dart:async';

import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:flutter/widgets.dart';

/// จางเข้าและขยับขึ้น 12px ตาม `motionPage` ทุกครั้งที่ [trigger] เปลี่ยน
///
/// ใช้กับเนื้อหาที่เปลี่ยนแทนที่เดิม เช่น สลับมุมมองย่อยหรือเปลี่ยนวันใน Time
/// วาดลูกตัวเดียวเสมอ ไม่ใช่สองตัวซ้อนแบบ `AnimatedSwitcher` ลดการเคลื่อนไหว
/// แล้วจึงไม่มีเนื้อหาเดิมค้าง
/// (docs/troubleshooting/animated-switcher-zero-duration-overlap.md)
/// วาดครั้งแรกไม่เล่น — หน้าที่เพิ่งเปิดมีการเคลื่อนไหวของตัวเองอยู่แล้ว
class PageEnter extends StatefulWidget {
  const PageEnter({required this.trigger, required this.child, super.key});

  /// ค่าที่เปลี่ยนแล้วต้องเล่นใหม่ เช่น มุมมองหรือวันที่
  final Object? trigger;
  final Widget child;

  /// ระยะที่เนื้อหาขยับขึ้นมาตอนเริ่ม
  static const offset = 12.0;

  @override
  State<PageEnter> createState() => _PageEnterState();
}

class _PageEnterState extends State<PageEnter>
    with SingleTickerProviderStateMixin {
  // สร้างใน initState ไม่ใช่ late ที่สร้างตอนใช้ครั้งแรก ไม่งั้นหน้าที่ไม่เคย
  // เล่นจะสร้าง ticker ตอน dispose
  // (docs/troubleshooting/late-animation-controller-created-in-dispose.md)
  late final AnimationController _controller;
  late final CurvedAnimation _curve;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: motionPage,
      value: 1,
    );
    _curve = CurvedAnimation(parent: _controller, curve: curvePage);
  }

  @override
  void didUpdateWidget(PageEnter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trigger == widget.trigger) return;
    // ลดการเคลื่อนไหวได้ระยะศูนย์ forward จบที่ 1 ในเฟรมเดียวกัน
    _controller.duration = context.motion(motionPage);
    unawaited(_controller.forward(from: 0));
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      child: AnimatedBuilder(
        animation: _curve,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, PageEnter.offset * (1 - _curve.value)),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}
