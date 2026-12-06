import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/features/time/domain/conflict.dart';
import 'package:flutter/material.dart';

/// แถบเตือนเหนือตารางนัด: "มีนัดชนกัน N คู่" กับรายละเอียดของคู่แรก
///
/// ชื่อนัดอยู่ในอัญประกาศ “ ” แบบเดียวกับคำเตือนในฟอร์มนัด ภาษาไทยไม่มีช่องว่าง
/// คั่นคำ ไม่มีวงเล็บจะอ่านไม่ออกว่าชื่อนัดจบตรงไหน
class ConflictBanner extends StatelessWidget {
  const ConflictBanner({required this.pairs, super.key})
    : assert(pairs.length > 0, 'แถบเตือนต้องมีนัดชนอย่างน้อยหนึ่งคู่');

  final List<ConflictPair> pairs;

  /// หัวแถบ เช่น "มีนัดชนกัน 2 คู่"
  static String titleOf(List<ConflictPair> pairs) =>
      'มีนัดชนกัน ${pairs.length} คู่';

  /// รายละเอียดของ [pair] เช่น "“พบลูกค้า” กับ “กินข้าวกับทีม” ทับกัน 30 นาที"
  static String detailOf(ConflictPair pair) =>
      '“${pair.first.title}” กับ “${pair.second.title}” '
      'ทับกัน ${pair.minutes} นาที'
      '${pair.includesTravel ? ' รวมเวลาเดินทาง' : ''}';

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final title = titleOf(pairs);
    final detail = detailOf(pairs.first);

    return Semantics(
      container: true,
      label: '$title $detail',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
        decoration: BoxDecoration(
          color: t.statusOverdueBg,
          border: Border.all(color: t.statusOverdueFg, width: 1.5),
          borderRadius: BorderRadius.circular(radiusInput),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: t.conflictBadgeFill,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.warning_amber_rounded,
                size: 20,
                color: t.conflictBadgeInk,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: text.bodyLarge!.copyWith(color: t.statusOverdueFg),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    detail,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium!.copyWith(color: t.ink),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
