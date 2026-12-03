import 'dart:async';

import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/settings_row.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:chronoshifts/features/auth/presentation/widgets/account_sheet.dart';
import 'package:chronoshifts/features/auth/presentation/widgets/auth_settings_section.dart';
import 'package:chronoshifts/features/export/presentation/cubit/export_cubit.dart';
import 'package:chronoshifts/features/export/presentation/widgets/export_settings_section.dart';
import 'package:chronoshifts/features/import/presentation/cubit/import_cubit.dart';
import 'package:chronoshifts/features/import/presentation/widgets/import_settings_section.dart';
import 'package:chronoshifts/features/settings/domain/theme_preference.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/sub_visibility_cubit.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

const appVersion = '1.0.0';

Future<void> openSettingsSheet(BuildContext context) {
  clearStaleAuthFeedback(context);
  return showAppSheet<void>(
    context: context,
    builder: (_) => MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => getIt<ExportCubit>()),
        BlocProvider(create: (_) => getIt<ImportCubit>()),
      ],
      child: const SettingsSheet(),
    ),
  );
}

class SettingsSheet extends StatelessWidget {
  const SettingsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return SheetShell(
      title: 'ตั้งค่า',
      accent: spaceAccent,
      bottomBar: const SheetCloseBar(label: 'เสร็จสิ้น'),
      children: [
        const AuthSettingsSection(),
        const _SectionLabel('ข้อมูล'),
        const ExportSettingsSection(),
        Divider(height: 1, color: t.lineSoft),
        const ImportSettingsSection(),
        const _SectionLabel('การแสดงผล'),
        BlocBuilder<ThemeCubit, ThemePreference>(
          builder: (context, selected) => LayoutBuilder(
            builder: (context, constraints) {
              // ชื่อธีมต้องเต็มขนาดเสมอ วางสามช่องไม่พอก็เรียงลงมาแทนการย่อ
              final perOption = (constraints.maxWidth - 16) / 3;
              final fits =
                  perOption >= _ThemeOption.labelRoom(context) + _optionChrome;
              final options = [
                for (final preference in ThemePreference.values)
                  _ThemeOption(
                    preference: preference,
                    selected: selected == preference,
                  ),
              ];
              if (!fits) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: options,
                );
              }
              return Row(
                spacing: 8,
                children: [
                  for (final option in options) Expanded(child: option),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Divider(height: 1, color: t.lineSoft),
        BlocBuilder<SubVisibilityCubit, bool>(
          builder: (context, hidden) => SettingsRow(
            icon: Icons.subscriptions_outlined,
            label: 'ซ่อนแท็บ Subscription',
            subtitle: 'ซ่อนปุ่ม Sub ในแถบล่าง',
            trailing: Switch(
              value: hidden,
              activeThumbColor: subAccent.hex,
              onChanged: (value) => unawaited(
                context.read<SubVisibilityCubit>().setHidden(hidden: value),
              ),
            ),
          ),
        ),
        const _SectionLabel('เกี่ยวกับแอป'),
        const SettingsRow(
          icon: Icons.info_outline_rounded,
          label: 'เวอร์ชันแอป',
          trailing: _VersionLabel(),
        ),
      ],
    );
  }
}

/// หัวข้อคั่นกลุ่มในแผงตั้งค่า รายการยาวจนต้องเลื่อน จึงต้องกวาดตาหาได้
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(height: 1, color: t.lineSoft),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
          child: Semantics(
            header: true,
            // Android ประกาศ heading จาก headingLevel เท่านั้น
            // flag header ใช้กับ iOS
            headingLevel: 2,
            child: Text(
              text,
              style: Theme.of(
                context,
              ).textTheme.labelSmall!.copyWith(color: t.ink2),
            ),
          ),
        ),
      ],
    );
  }
}

/// ระยะขอบซ้ายขวารวมเส้นขอบของตัวเลือกธีม
const _optionChrome = 19.0;

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({required this.preference, required this.selected});

  final ThemePreference preference;
  final bool selected;

  static const _iconRoom = 23.0;

  /// ความกว้างที่ชื่อธีมที่ยาวที่สุดต้องใช้ ณ ขนาดตัวอักษรปัจจุบัน
  static double labelRoom(BuildContext context) => singleLineWidth(
    context,
    'ตามระบบ',
    Theme.of(context).textTheme.labelLarge!,
  ).ceilToDouble();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final (label, icon) = switch (preference) {
      ThemePreference.system => ('ตามระบบ', Icons.brightness_auto_outlined),
      ThemePreference.light => ('สว่าง', Icons.light_mode_outlined),
      ThemePreference.dark => ('มืด', Icons.dark_mode_outlined),
    };
    final foreground = selected ? t.inkOf(spaceAccent) : t.ink2;

    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          hapticSelect(context);
          unawaited(context.read<ThemeCubit>().setPreference(preference));
        },
        child: MinTapTarget(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
            decoration: BoxDecoration(
              color: selected ? t.surfaceOf(spaceAccent) : t.surface,
              border: Border.all(
                color: selected ? spaceAccent.hex : t.line,
                width: 1.5,
              ),
              borderRadius: BorderRadius.circular(radiusButton),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) => Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // ไม่พอให้ชื่อธีมก่อน ไอคอนเป็นแค่ของประกอบ
                  if (constraints.maxWidth >=
                      labelRoom(context) + _iconRoom) ...[
                    Icon(icon, size: 17, color: foreground),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      style: Theme.of(
                        context,
                      ).textTheme.labelLarge!.copyWith(color: foreground),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VersionLabel extends StatelessWidget {
  const _VersionLabel();

  @override
  Widget build(BuildContext context) => Text(
    appVersion,
    style: Theme.of(
      context,
    ).textTheme.bodySmall!.copyWith(color: context.tokens.ink2),
  );
}
