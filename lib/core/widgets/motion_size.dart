import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:flutter/widgets.dart';

/// `AnimatedSize` ที่ปิดได้เมื่อเครื่องตั้งลดการเคลื่อนไหว
///
/// ลดการเคลื่อนไหวแล้วคืน [child] ตรง ๆ ไม่ผ่าน `AnimatedSize` เพราะระยะศูนย์
/// ทำให้มันเริ่มแล้วจบแอนิเมชันกลาง layout และล้มด้วย "RenderAnimatedSize was
/// mutated in its own performLayout" ทันทีที่ขนาดของลูกเปลี่ยน
/// (docs/troubleshooting/animated-size-zero-duration-layout-error.md)
class MotionSize extends StatelessWidget {
  const MotionSize({
    required this.duration,
    required this.curve,
    required this.child,
    this.alignment = Alignment.topCenter,
    super.key,
  });

  /// token การเคลื่อนไหว เช่น `motionPage` ยังไม่ผ่าน [MotionContext.motion]
  final Duration duration;
  final Curve curve;
  final AlignmentGeometry alignment;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duration = context.motion(this.duration);
    if (duration == Duration.zero) return child;
    return AnimatedSize(
      duration: duration,
      curve: curve,
      alignment: alignment,
      child: child,
    );
  }
}
