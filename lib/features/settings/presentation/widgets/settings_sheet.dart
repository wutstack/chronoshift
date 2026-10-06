import 'dart:async';

import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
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

Future<void> openSettingsSheet(BuildContext context) => showAppSheet<void>(
  context: context,
  builder: (_) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => getIt<ExportCubit>()),
      BlocProvider(create: (_) => getIt<ImportCubit>()),
    ],
    child: const SettingsSheet(),
  ),
);

class SettingsSheet extends StatelessWidget {
  const SettingsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return SheetShell(
      title: 'ตั้งค่า',
      accent: spaceAccent,
      bottomBar: const _DoneBar(),
      children: [
        const AuthSettingsSection(),
        Divider(height: 1, color: t.lineSoft),
        const ExportSettingsSection(),
        Divider(height: 1, color: t.lineSoft),
        const ImportSettingsSection(),
        Divider(height: 1, color: t.lineSoft),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Text(
            'การแสดงผล',
            style: Theme.of(
              context,
            ).textTheme.labelSmall!.copyWith(color: t.ink2),
          ),
        ),
        BlocBuilder<ThemeCubit, ThemePreference>(
          builder: (context, selected) => Row(
            children: [
              for (final preference in ThemePreference.values) ...[
                if (preference != ThemePreference.values.first)
                  const SizedBox(width: 8),
                Expanded(
                  child: _ThemeOption(
                    preference: preference,
                    selected: selected == preference,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        Divider(height: 1, color: t.lineSoft),
        BlocBuilder<SubVisibilityCubit, bool>(
          builder: (context, hidden) => _SettingsRow(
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
        Divider(height: 1, color: t.lineSoft),
        const _SettingsRow(
          icon: Icons.schedule_outlined,
          label: 'เวอร์ชันแอป',
          trailing: _VersionLabel(),
        ),
        Divider(height: 1, color: t.lineSoft),
      ],
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({required this.preference, required this.selected});

  final ThemePreference preference;
  final bool selected;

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
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 17, color: foreground),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.label,
    required this.trailing,
    this.subtitle,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 11),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: t.inset,
              borderRadius: BorderRadius.circular(radiusInput),
            ),
            child: Icon(icon, size: 18, color: t.ink2),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, style: text.bodyMedium),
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
          trailing,
        ],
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
    ).textTheme.bodySmall!.copyWith(color: context.tokens.ink3),
  );
}

class _DoneBar extends StatelessWidget {
  const _DoneBar();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
      child: Semantics(
        button: true,
        child: GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: t.inset,
              border: Border.all(color: t.line),
              borderRadius: BorderRadius.circular(radiusButton),
            ),
            child: Text(
              'เสร็จสิ้น',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ),
      ),
    );
  }
}
