import 'package:flutter/material.dart';

/// เป้าแตะขั้นต่ำตาม accessibility requirement ของแอป
///
/// ตัว visual ข้างในยังคงขนาดตามดีไซน์ แต่พื้นที่รับการแตะต้องไม่น้อยกว่า
/// 48×48 logical pixels เพื่อให้กดได้สะดวกทั้งนิ้วและ assistive technology.
class MinTapTarget extends StatelessWidget {
  const MinTapTarget({
    required this.child,
    this.alignment = Alignment.center,
    super.key,
  });

  final Widget child;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      child: Align(
        alignment: alignment,
        widthFactor: 1,
        heightFactor: 1,
        child: child,
      ),
    );
  }
}
