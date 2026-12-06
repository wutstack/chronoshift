import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:flutter/widgets.dart';

/// ข้อความหลายก้อนคั่นด้วย " · " ที่ขึ้นบรรทัดใหม่ตรงตัวคั่นเมื่อไม่พอบรรทัด
///
/// ภาษาไทยไม่มีช่องว่างคั่นคำ ปล่อยให้ตัดบรรทัดเองแล้วคำอย่าง "รายเดือน"
/// หรือ "คลาวด์/จัดเก็บ" จะหักกลางคำ
/// (docs/troubleshooting/thai-text-squeezed-beside-controls.md)
class DotSeparatedText extends StatelessWidget {
  const DotSeparatedText(this.pieces, {required this.style, super.key});

  final List<String> pieces;
  final TextStyle style;

  /// ตัวคั่นระหว่างก้อน
  static const separator = ' · ';

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final lines = <String>[];
        var current = pieces.first;
        for (final piece in pieces.skip(1)) {
          final joined = '$current$separator$piece';
          if (singleLineWidth(context, joined, style) <= constraints.maxWidth) {
            current = joined;
          } else {
            lines.add('$current${separator.trimRight()}');
            current = piece;
          }
        }
        lines.add(current);
        return Text(lines.join('\n'), style: style);
      },
    );
  }
}
