import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/lens_entrance.dart';
import 'package:chronoshifts/features/today/domain/today_digest.dart';
import 'package:flutter/material.dart';

/// หัวข้อของ Today: คำทักทาย แล้ว "วันนี้มี" ตามด้วยป้าย "N งาน" / "M นัด"
///
/// ป้ายขึ้นเฉพาะที่ไม่เป็นศูนย์ ศูนย์ทั้งคู่เป็น "วันนี้ยังว่าง" ป้ายแต่ละอัน
/// เป็นก้อนเดียว ไม่พอบรรทัดให้ขึ้นบรรทัดใหม่ทั้งก้อน ห้ามตัดกลางป้าย
/// screen reader อ่านทั้งหัวข้อเป็นประโยคเดียว
class TodayHeading extends StatelessWidget {
  const TodayHeading({required this.digest, super.key});

  final TodayDigest digest;

  /// ตัวใหญ่อยู่แล้ว ขยายเกินนี้จอแคบจะเหลือคำละบรรทัด
  static const _maxTextScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = Theme.of(context).textTheme.headlineLarge!;
    final tasks = digest.tasks.total;
    final events = digest.events.length;
    final chips = [
      if (tasks > 0) (label: '$tasks งาน', lens: Lens.space),
      if (events > 0) (label: '$events นัด', lens: Lens.time),
    ];
    final sentence = chips.isEmpty
        ? '${digest.greeting} วันนี้ยังว่าง'
        : '${digest.greeting} วันนี้มี ${chips.map((c) => c.label).join(' ')}';

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxTextScale,
      child: Semantics(
        container: true,
        header: true,
        headingLevel: 1,
        label: sentence,
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(digest.greeting, style: style),
              if (chips.isEmpty)
                Text('วันนี้ยังว่าง', style: style)
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('วันนี้มี', style: style),
                    for (final chip in chips)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: chip.lens.accent.hex,
                          borderRadius: BorderRadius.circular(radiusChip),
                        ),
                        child: CountUpText(
                          chip.label,
                          style: style.copyWith(color: t.inkOnAccent),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
