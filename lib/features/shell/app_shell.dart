import 'dart:async';

import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/sub_visibility_cubit.dart';
import 'package:chronoshifts/features/settings/presentation/widgets/settings_sheet.dart';
import 'package:chronoshifts/features/shell/add_dispatch.dart';
import 'package:chronoshifts/features/shell/widgets/lens_nav_bar.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_sheet_launcher.dart';
import 'package:chronoshifts/features/time/presentation/cubit/time_view_cubit.dart';
import 'package:chronoshifts/features/today/domain/today_digest.dart';
import 'package:chronoshifts/features/today/presentation/cubit/today_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// กรอบของแอป: หัวจอ + เนื้อของ Lens ปัจจุบัน + แถบล่าง
///
/// สร้างครั้งเดียวและอยู่ยาว ส่วนเนื้อข้างในสลับด้วย `StatefulShellRoute`
/// ซึ่งเก็บ state ของทุกสาขาไว้ให้ (`IndexedStack`)
class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  Lens get _current => Lens.values[navigationShell.currentIndex];

  void _select(BuildContext context, Lens lens) {
    if (lens == _current) return;
    hapticSelect(context);
    navigationShell.goBranch(lens.index);
  }

  @override
  Widget build(BuildContext context) {
    final hideSub = context.watch<SubVisibilityCubit>().state;
    final visibleLenses = hideSub
        ? const [Lens.today, Lens.space, Lens.time]
        : Lens.values;

    return BlocListener<SubVisibilityCubit, bool>(
      listenWhen: (previous, current) => !previous && current,
      listener: (context, hidden) {
        if (hidden && navigationShell.currentIndex == Lens.sub.index) {
          navigationShell.goBranch(Lens.today.index);
        }
      },
      child: Scaffold(
        body: Stack(
          children: [
            Column(
              children: [
                SafeArea(bottom: false, child: _Header(lens: _current)),
                // Navigator ซ้อนของแต่ละสาขามี barrier ที่ซ่อน semantics
                // ของทุกอย่างที่วาดก่อนหน้าในกล่องเดียวกัน ถ้าไม่กั้นไว้
                // หัวจอทั้งแถบ รวมปุ่มตั้งค่า จะหายไปจาก screen reader
                Expanded(
                  child: Semantics(container: true, child: navigationShell),
                ),
              ],
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: LensNavBar(
                lenses: visibleLenses,
                current: _current,
                onSelect: (lens) => _select(context, lens),
                onAdd: () {
                  hapticSelect(context);
                  openAddSheet(context, _current);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.lens});

  final Lens lens;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final t = context.tokens;
    // ต้นแบบกว้าง 390 จอแคบกว่านั้นปุ่มโปรเจกต์กับป้าย Lens จะบีบชื่อหน้าจนอ่าน
    // ไม่ออก ป้ายซ้ำกับแถบล่างอยู่แล้วจึงถอยก่อน
    final width = MediaQuery.sizeOf(context).width;
    final roomy = width >= scaledLength(context, 390);
    // แคบกว่านี้ชื่อหน้าถูกตัดแม้ป้ายจะถอยแล้ว ต้องลดปุ่มโปรเจกต์เหลือไอคอนด้วย
    final compact = width < scaledLength(context, 320);
    // Today เป็นวันนี้เสมอ หัวข้อจึงเป็นวันที่ คำบรรยายเป็นวันในสัปดาห์
    // กับคำทักทาย
    // ส่วน Time มีสามมุมมองย่อย คำบรรยายเปลี่ยนตามที่เปิดอยู่
    final now = lens == Lens.today
        ? context.watch<TodayCubit>().state.now
        : null;
    final title = now == null ? lens.title : thaiFullDate(now);
    final subtitle = switch (lens) {
      Lens.today => '${thaiWeekday(now!)} · ${todayGreeting(now)}',
      Lens.time => context.watch<TimeViewCubit>().state.subtitle,
      _ => lens.subtitle,
    };
    final subtitleStyle = text.bodySmall!.copyWith(color: t.ink2);
    final subtitleText = Text(
      subtitle,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: subtitleStyle,
    );
    // ที่ว่างข้างหัวข้อ เมื่อหักระยะขอบ ปุ่มตั้งค่า และปุ่มโปรเจกต์แบบไอคอน
    final besideTitle = width - 102 - (lens == Lens.space ? 48 : 0);
    // บีบไว้ข้างหัวข้อ คำไทยจะหักกลางคำ จอแคบจึงให้ลงมาเต็มความกว้างแทน
    final subtitleBelow =
        compact &&
        singleLineWidth(context, subtitle, subtitleStyle) > besideTitle;

    final titleRow = Row(
      children: [
        Semantics(
          button: true,
          label: 'ตั้งค่า',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              hapticSelect(context);
              unawaited(openSettingsSheet(context));
            },
            child: MinTapTarget(
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: t.surfaceOf(spaceAccent),
                  border: Border.all(color: t.line),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.person_outline_rounded,
                  size: 21,
                  color: t.inkOf(spaceAccent),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // 24px ใหญ่อยู่แล้ว ขยายเกินนี้ชื่อหน้าไม่พอวางบนจอแคบ
              MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.3,
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleLarge,
                ),
              ),
              if (!subtitleBelow) ...[
                const SizedBox(height: 1),
                subtitleText,
              ],
            ],
          ),
        ),
        const SizedBox(width: 11),
        if (lens == Lens.space) _AddProjectChip(iconOnly: compact),
        if (lens == Lens.space && roomy) const SizedBox(width: 8),
        if (roomy || (lens != Lens.space && !compact)) _LensBadge(lens: lens),
      ],
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: subtitleBelow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [titleRow, subtitleText],
            )
          : titleRow,
    );
  }
}

/// ปุ่มสร้างโปรเจกต์ โผล่เฉพาะตอนอยู่ Lens Space ตามดีไซน์
class _AddProjectChip extends StatelessWidget {
  const _AddProjectChip({required this.iconOnly});

  final bool iconOnly;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      button: true,
      label: iconOnly ? 'เพิ่มโปรเจกต์' : null,
      child: GestureDetector(
        onTap: () {
          hapticSelect(context);
          unawaited(openProjectSheet(context));
        },
        child: MinTapTarget(
          child: Container(
            padding: EdgeInsets.fromLTRB(9, 6, iconOnly ? 9 : 12, 6),
            decoration: BoxDecoration(
              color: t.surfaceOf(spaceAccent),
              borderRadius: BorderRadius.circular(radiusChip),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.add_rounded,
                  size: 14,
                  color: t.inkOf(spaceAccent),
                ),
                if (!iconOnly) ...[
                  const SizedBox(width: 4),
                  Text(
                    'โปรเจกต์',
                    style: Theme.of(context).textTheme.labelSmall!.copyWith(
                      color: t.inkOf(spaceAccent),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ป้ายทึบมุมขวาบนที่บอกว่าตอนนี้อยู่ Lens ไหน
class _LensBadge extends StatelessWidget {
  const _LensBadge({required this.lens});

  final Lens lens;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Container(
      padding: const EdgeInsets.fromLTRB(11, 6, 13, 6),
      decoration: BoxDecoration(
        color: t.solid,
        borderRadius: BorderRadius.circular(radiusChip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: lens.accent.hex,
            ),
          ),
          const SizedBox(width: 7),
          Text(
            lens.label,
            style: Theme.of(
              context,
            ).textTheme.labelMedium!.copyWith(color: t.solidFg),
          ),
        ],
      ),
    );
  }
}
