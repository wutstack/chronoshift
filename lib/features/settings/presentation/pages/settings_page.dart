import 'dart:async';

import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/round_icon_button.dart';
import 'package:chronoshifts/core/widgets/settings_row.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:chronoshifts/features/auth/presentation/widgets/account_card.dart';
import 'package:chronoshifts/features/auth/presentation/widgets/account_sheet.dart';
import 'package:chronoshifts/features/export/presentation/cubit/export_cubit.dart';
import 'package:chronoshifts/features/export/presentation/widgets/export_settings_section.dart';
import 'package:chronoshifts/features/import/presentation/cubit/import_cubit.dart';
import 'package:chronoshifts/features/import/presentation/widgets/import_settings_section.dart';
import 'package:chronoshifts/features/settings/domain/theme_preference.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/sub_visibility_cubit.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

const appVersion = '1.0.0';

/// เปิดหน้าตั้งค่าทับ Lens ปัจจุบัน
void openSettings(BuildContext context) {
  // ผลของการกระทำครั้งก่อน เช่น เข้าสู่ระบบไม่สำเร็จ ไม่ควรค้างมาถึงตอนเปิดใหม่
  clearStaleAuthFeedback(context);
  unawaited(context.push<void>(SettingsPage.path));
}

/// หน้าตั้งค่าเต็มจอเหนือ shell ไม่มีแถบล่าง (ADR-0010)
///
/// cubit ของส่งออก/นำเข้าเกิดและตายกับหน้านี้ ปิดหน้าระหว่างทำงาน งานยังทำ
/// จนจบและแจ้งผลด้วยแถบลอยแทน
/// (docs/troubleshooting/settings-closed-during-import-export.md)
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  static const path = '/settings';

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => getIt<ExportCubit>()),
        BlocProvider(create: (_) => getIt<ImportCubit>()),
      ],
      child: const SettingsView(),
    );
  }
}

/// เนื้อของหน้าตั้งค่า อ่าน cubit ทั้งหมดจาก context
class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  /// ระยะห่างระหว่างหมวด
  static const _gap = 22.0;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        // ไม่ใช่ ListView หน้านี้ไม่ใช่รายการ screen reader จะได้ไม่บอก
        // "1 of N. In list" ที่หัวข้อ
        // (docs/troubleshooting/screen-reader-misses-buttons.md อาการ 8)
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 10, 16, 40 + bottom),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(),
              SizedBox(height: _gap),
              AccountCard(),
              // การ์ดแจ้งเตือนมาใน notification ticket 04
              _Section(
                title: 'ข้อมูล',
                children: [
                  ExportSettingsSection(),
                  _CardDivider(),
                  ImportSettingsSection(),
                ],
              ),
              _Section(
                title: 'การแสดงผล',
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(4, 12, 4, 12),
                    child: _ThemeChoices(),
                  ),
                  _CardDivider(),
                  _HideSubRow(),
                ],
              ),
              _Section(
                title: 'เกี่ยวกับแอป',
                children: [
                  SettingsRow(
                    icon: Icons.info_outline_rounded,
                    label: 'เวอร์ชันแอป',
                    trailing: _VersionLabel(),
                  ),
                ],
              ),
              SignOutButton(padding: EdgeInsets.only(top: _gap)),
            ],
          ),
        ),
      ),
    );
  }
}

/// หัวข้อใหญ่ไม่ขยายเกินนี้ แบบเดียวกับหัวจอของ Lens
const _headerMaxTextScale = 1.3;

class _Header extends StatelessWidget {
  const _Header();

  void _leave(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Lens.today.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _headerMaxTextScale,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RoundIconButton(
            icon: Icons.chevron_left_rounded,
            label: 'กลับ',
            fill: t.raised,
            border: t.raisedBorder,
            onTap: () => _leave(context),
          ),
          const SizedBox(height: 12),
          Semantics(
            header: true,
            // Android ประกาศ heading จาก headingLevel เท่านั้น
            // (docs/troubleshooting/talkback-heading-not-announced.md)
            headingLevel: 1,
            child: Text(
              'ตั้งค่า',
              style: Theme.of(context).textTheme.headlineLarge,
            ),
          ),
        ],
      ),
    );
  }
}

/// หมวดหนึ่งหมวด: หัวหมวดที่เป็น heading กับการ์ดของหมวด
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Padding(
      padding: const EdgeInsets.only(top: SettingsView._gap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
            child: Semantics(
              header: true,
              headingLevel: 2,
              child: Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.labelMedium!.copyWith(color: t.ink2),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: t.surface,
              borderRadius: BorderRadius.circular(radiusCard),
              boxShadow: t.shadowCard,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

class _CardDivider extends StatelessWidget {
  const _CardDivider();

  @override
  Widget build(BuildContext context) => Divider(
    height: 1,
    thickness: 1,
    indent: 4,
    endIndent: 4,
    color: context.tokens.lineSoft,
  );
}

class _HideSubRow extends StatelessWidget {
  const _HideSubRow();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SubVisibilityCubit, bool>(
      builder: (context, hidden) => SettingsRow.toggle(
        icon: Icons.visibility_off_outlined,
        label: 'ซ่อนแท็บ Subscription',
        // WORD JOINER กันคำหักกลางคำตอนตัวอักษรใหญ่บนจอแคบ
        subtitle: 'ซ่อนปุ่ม Sub ในแถบ\u2060ล่าง',
        value: hidden,
        activeColor: subAccent.hex,
        onChanged: (value) => unawaited(
          context.read<SubVisibilityCubit>().setHidden(hidden: value),
        ),
      ),
    );
  }
}

/// ธีมสามช่อง ไอคอนอยู่บนชื่อ
///
/// ชื่อธีมต้องเต็มขนาดเสมอ วางสามช่องไม่พอก็เรียงลงมาแทนการย่อ
class _ThemeChoices extends StatelessWidget {
  const _ThemeChoices();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemePreference>(
      builder: (context, selected) => LayoutBuilder(
        builder: (context, constraints) {
          final perOption = (constraints.maxWidth - 16) / 3;
          final stacked =
              perOption < _ThemeOption.labelRoom(context) + _optionChrome;
          final options = [
            for (final preference in ThemePreference.values)
              _ThemeOption(
                preference: preference,
                selected: selected == preference,
                stacked: stacked,
              ),
          ];
          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: options,
            );
          }
          return Row(
            spacing: 8,
            children: [for (final option in options) Expanded(child: option)],
          );
        },
      ),
    );
  }
}

/// ระยะขอบซ้ายขวารวมเส้นขอบของตัวเลือกธีม
const _optionChrome = 19.0;

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.preference,
    required this.selected,
    required this.stacked,
  });

  final ThemePreference preference;
  final bool selected;

  /// เรียงลงมาทีละแถว ไอคอนอยู่หน้าชื่อแทนบนชื่อ
  final bool stacked;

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
      ThemePreference.system => ('ตามระบบ', Icons.contrast_rounded),
      ThemePreference.light => ('สว่าง', Icons.light_mode_outlined),
      ThemePreference.dark => ('มืด', Icons.dark_mode_outlined),
    };
    final foreground = selected ? t.inkOnAccent : t.ink2;
    final style = Theme.of(context).textTheme.labelLarge!.copyWith(
      color: foreground,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
    );
    final name = Text(label, textAlign: TextAlign.center, style: style);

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
            // MinTapTarget จัดลูกด้วย Align ซึ่งปล่อยความกว้าง ช่องจะหดตาม
            // ชื่อ ต้องขอเต็มช่องเอง
            width: double.infinity,
            constraints: BoxConstraints(minHeight: stacked ? 0 : 76),
            padding: EdgeInsets.symmetric(
              horizontal: 8,
              vertical: stacked ? 13 : 10,
            ),
            decoration: BoxDecoration(
              color: selected ? spaceAccent.hex : t.inset,
              border: Border.all(
                // ธีมสว่าง พื้นเขียวมะนาวต้องมีขอบเข้มถึงจะเห็นเป็นช่อง
                color: selected
                    ? t.swatchBorderOf(spaceAccent) ?? spaceAccent.hex
                    : t.line,
                width: 1.5,
              ),
              borderRadius: BorderRadius.circular(radiusButton),
            ),
            child: stacked
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, size: 18, color: foreground),
                      const SizedBox(width: 8),
                      Flexible(child: name),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, size: 22, color: foreground),
                      const SizedBox(height: 6),
                      name,
                    ],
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
    ).textTheme.titleSmall!.copyWith(color: context.tokens.ink2),
  );
}
