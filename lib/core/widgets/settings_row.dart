import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:flutter/material.dart';

/// แถวในหน้าตั้งค่าและแผงบัญชี: ไอคอน ชื่อ คำอธิบาย และของท้ายแถว
///
/// ไม่ส่ง [onTap] และไม่ [busy] = แถวเฉย ๆ ของท้ายแถวกดได้เอง
/// แถวที่เป็นสวิตช์ใช้ [SettingsRow.toggle] ซึ่งแตะได้ทั้งแถว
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
  }) : toggleValue = null,
       onToggle = null,
       toggleColor = null;

  /// แถวที่มีสวิตช์ท้ายแถว แตะตรงไหนของแถวก็สลับ
  ///
  /// คนมักแตะที่ชื่อแถว ถ้ารับแค่ที่ตัวสวิตช์ การแตะครั้งแรกจะไม่มีผล
  /// screen reader ยังได้ยินแถวเป็นสวิตช์ที่มีชื่อและสถานะเปิด/ปิด
  const SettingsRow.toggle({
    required this.icon,
    required this.label,
    required bool value,
    required ValueChanged<bool> onChanged,
    this.subtitle,
    Color? activeColor,
    super.key,
  }) : toggleValue = value,
       onToggle = onChanged,
       toggleColor = activeColor,
       trailing = null,
       onTap = null,
       semanticLabel = null,
       danger = false,
       busy = false;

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

  /// ค่าของสวิตช์ใน [SettingsRow.toggle]
  final bool? toggleValue;
  final ValueChanged<bool>? onToggle;

  /// สีของปุ่มสวิตช์ตอนเปิด
  final Color? toggleColor;

  static const _iconWithTrailingMinWidth = 200.0;

  /// กล่องไอคอนหน้าแถว
  static const iconTileSize = 40.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final actionable = onTap != null || busy;
    final onToggle = this.onToggle;
    final end = onToggle == null
        ? trailing
        : Switch(
            value: toggleValue!,
            activeThumbColor: toggleColor,
            onChanged: onToggle,
          );
    // มีสวิตช์ท้ายแถวแล้วที่เหลือไม่พอ คำยาวอย่าง Subscription จะหักกลางคำ
    // ไอคอนเป็นแค่ของประกอบ จึงถอยก่อน ขนาดตัวอักษรยังเท่าเดิม
    final showIcon =
        end == null ||
        MediaQuery.sizeOf(context).width >=
            scaledLength(context, _iconWithTrailingMinWidth);

    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 11),
      child: Row(
        children: [
          if (showIcon) ...[
            Container(
              width: iconTileSize,
              height: iconTileSize,
              decoration: BoxDecoration(
                color: danger ? t.statusOverdueBg : t.sunk,
                borderRadius: BorderRadius.circular(radiusIconTile),
              ),
              child: Icon(
                icon,
                size: 20,
                color: danger ? t.statusOverdueFg : t.ink,
              ),
            ),
            const SizedBox(width: 14),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: text.bodyLarge!.copyWith(
                    color: danger ? t.statusOverdueFg : t.ink,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: text.bodySmall!.copyWith(color: t.ink2),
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
            end ??
                (onTap == null
                    ? const SizedBox.shrink()
                    : Icon(Icons.chevron_right_rounded, color: t.ink3)),
        ],
      ),
    );

    if (onToggle != null) {
      // การแตะทั้งแถวมีไว้ให้นิ้ว screen reader ใช้ action ของสวิตช์
      // ที่รวมอยู่ในโหนดเดียวกับชื่อแถวอยู่แล้ว ซึ่งบอกสถานะเปิด/ปิดด้วย
      return MergeSemantics(
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            excludeFromSemantics: true,
            onTap: () => onToggle(!toggleValue!),
            borderRadius: BorderRadius.circular(radiusInput),
            child: MinTapTarget(child: row),
          ),
        ),
      );
    }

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
