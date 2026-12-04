import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:flutter/material.dart';

/// แถวในแผงตั้งค่า: ไอคอน ชื่อ คำอธิบาย และของท้ายแถว
///
/// ไม่ส่ง [onTap] และไม่ [busy] = แถวเฉย ๆ ของท้ายแถวเช่นสวิตช์ยังกดได้เอง
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    required this.icon,
    required this.label,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.semanticLabel,
    this.danger = false,
    this.busy = false,
    super.key,
  });

  final IconData icon;
  final String label;
  final String? subtitle;

  /// ของท้ายแถว `null` = ลูกศรเมื่อแตะได้
  final Widget? trailing;
  final VoidCallback? onTap;

  /// คำที่ screen reader อ่านเมื่อต่างจาก [label] เช่น ตอนกำลังทำงาน
  final String? semanticLabel;

  /// การกระทำที่มีผลกับบัญชีหรือข้อมูล เช่น ออกจากระบบ
  final bool danger;

  /// กำลังทำงานอยู่ แตะไม่ได้และแสดงวงหมุนแทนของท้ายแถว
  final bool busy;

  static const _iconWithTrailingMinWidth = 200.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final actionable = onTap != null || busy;
    // มีสวิตช์ท้ายแถวแล้วที่เหลือไม่พอ คำยาวอย่าง Subscription จะหักกลางคำ
    // ไอคอนเป็นแค่ของประกอบ จึงถอยก่อน ขนาดตัวอักษรยังเท่าเดิม
    final showIcon =
        trailing == null ||
        MediaQuery.sizeOf(context).width >=
            scaledLength(context, _iconWithTrailingMinWidth);

    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 11),
      child: Row(
        children: [
          if (showIcon) ...[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: danger ? t.statusOverdueBg : t.inset,
                borderRadius: BorderRadius.circular(radiusInput),
              ),
              child: Icon(
                icon,
                size: 18,
                color: danger ? t.statusOverdueFg : t.ink2,
              ),
            ),
            const SizedBox(width: 13),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: text.bodyMedium!.copyWith(
                    color: danger ? t.statusOverdueFg : t.ink,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 1),
                  Text(
                    subtitle!,
                    style: text.labelSmall!.copyWith(color: t.ink2),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (busy)
            const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            trailing ??
                (onTap == null
                    ? const SizedBox.shrink()
                    : Icon(Icons.chevron_right_rounded, color: t.ink3)),
        ],
      ),
    );

    // ของท้ายแถวเช่นสวิตช์ต้องถูกอ่านพร้อมชื่อแถว ไม่งั้นได้ยินแค่ "สวิตช์ ปิด"
    if (!actionable) return MergeSemantics(child: row);

    return Semantics(
      button: true,
      enabled: onTap != null,
      label: semanticLabel ?? label,
      // excludeSemantics ตัดของในแถวออกหมดรวมทั้ง action แตะของ InkWell
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(radiusInput),
          child: MinTapTarget(child: row),
        ),
      ),
    );
  }
}
