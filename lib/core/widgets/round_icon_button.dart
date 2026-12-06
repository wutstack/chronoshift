import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:flutter/material.dart';

/// ปุ่มไอคอนวงกลม 44 เช่น ‹ › เปลี่ยนเดือนของตัวเลือกวันที่และปฏิทิน
///
/// เป้าแตะขยายเป็น 48 ด้วย [MinTapTarget] screen reader อ่าน [label] เป็นปุ่ม
/// โหนดของตัวเอง ไม่รวมกับข้อความข้าง ๆ
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.fill,
    this.border,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// พื้นของวง ไม่ส่ง = [AppTokens.sunk] ซึ่งเด่นบนพื้น sheet
  final Color? fill;

  /// เส้นขอบของวง ไม่ส่ง = ไม่มีขอบ
  final Color? border;

  static const size = 44.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final edge = border;

    return Semantics(
      container: true,
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: MinTapTarget(
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: fill ?? t.sunk,
              border: edge == null ? null : Border.all(color: edge),
            ),
            child: ExcludeSemantics(child: Icon(icon, size: 22, color: t.ink)),
          ),
        ),
      ),
    );
  }
}
