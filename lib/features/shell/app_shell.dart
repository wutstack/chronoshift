import 'dart:async';

import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/sub_visibility_cubit.dart';
import 'package:chronoshifts/features/settings/presentation/widgets/settings_sheet.dart';
import 'package:chronoshifts/features/shell/add_dispatch.dart';
import 'package:chronoshifts/features/shell/widgets/lens_nav_bar.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_sheet_launcher.dart';
import 'package:chronoshifts/features/time/presentation/cubit/time_view_cubit.dart';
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
    final visibleLenses = hideSub ? const [Lens.space, Lens.time] : Lens.values;

    return BlocListener<SubVisibilityCubit, bool>(
      listenWhen: (previous, current) => !previous && current,
      listener: (context, hidden) {
        if (hidden && navigationShell.currentIndex == Lens.sub.index) {
          navigationShell.goBranch(Lens.space.index);
        }
      },
      child: Scaffold(
        body: Stack(
          children: [
            Column(
              children: [
                SafeArea(bottom: false, child: _Header(lens: _current)),
                Expanded(child: navigationShell),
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
                onAdd: () => openAddSheet(context, _current),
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

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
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
                Text(
                  lens.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleLarge,
                ),
                const SizedBox(height: 1),
                Text(
                  // Time มีสองมุมมองย่อย คำบรรยายจึงเปลี่ยนตามที่เปิดอยู่
                  // ไม่ใช่ค่าคงที่ของ Lens เหมือนอีกสองตัว
                  lens == Lens.time
                      ? context.watch<TimeViewCubit>().state.subtitle
                      : lens.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall!.copyWith(color: t.ink2),
                ),
              ],
            ),
          ),
          const SizedBox(width: 11),
          if (lens == Lens.space) ...[
            const _AddProjectChip(),
            const SizedBox(width: 8),
          ],
          _LensBadge(lens: lens),
        ],
      ),
    );
  }
}

/// ปุ่มสร้างโปรเจกต์ โผล่เฉพาะตอนอยู่ Lens Space ตามดีไซน์
class _AddProjectChip extends StatelessWidget {
  const _AddProjectChip();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: () => openProjectSheet(context),
        child: MinTapTarget(
          child: Container(
            padding: const EdgeInsets.fromLTRB(9, 6, 12, 6),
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
                const SizedBox(width: 4),
                Text(
                  'โปรเจกต์',
                  style: Theme.of(context).textTheme.labelSmall!.copyWith(
                    color: t.inkOf(spaceAccent),
                  ),
                ),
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
