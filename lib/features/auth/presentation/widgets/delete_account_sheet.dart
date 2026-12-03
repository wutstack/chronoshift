import 'dart:async';

import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:chronoshifts/features/auth/presentation/widgets/account_sheet.dart';
import 'package:chronoshifts/features/export/presentation/cubit/export_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// เปิดขั้นตอนลบบัญชี: อธิบายและเสนอส่งออก → ยืนยันซ้ำ → ลบ
///
/// [createExportCubit] มีไว้ให้เทสต์ ปกติใช้ตัวเดียวกับแผงตั้งค่า
Future<void> openDeleteAccountSheet(
  BuildContext context, {
  ExportCubit Function()? createExportCubit,
}) async {
  await showAppSheet<void>(
    context: context,
    builder: (_) => BlocProvider(
      create: (_) => createExportCubit?.call() ?? getIt<ExportCubit>(),
      child: const DeleteAccountSheet(),
    ),
  );
  // ลบไม่สำเร็จแล้วปิดไป ข้อความนั้นไม่เกี่ยวกับสิ่งที่ผู้ใช้จะทำต่อ
  if (context.mounted) clearStaleAuthFeedback(context);
}

enum _Step { explain, confirm }

class DeleteAccountSheet extends StatefulWidget {
  const DeleteAccountSheet({super.key});

  @override
  State<DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends State<DeleteAccountSheet> {
  _Step _step = _Step.explain;
  bool _understood = false;

  /// กดลบไปแล้วอย่างน้อยครั้งหนึ่ง ข้อความผิดพลาดจึงเป็นของขั้นตอนนี้
  bool _attempted = false;

  void _goTo(_Step step) {
    hapticSelect(context);
    setState(() => _step = step);
  }

  void _delete() {
    hapticSelect(context);
    setState(() => _attempted = true);
    unawaited(context.read<AuthCubit>().deleteAccount());
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      // บัญชีหายไปแล้ว ไม่ว่าจากการลบนี้หรือเซสชันถูกตัด ขั้นตอนนี้จบ
      listenWhen: (previous, current) =>
          previous.user != null && current.user == null,
      listener: (context, state) => Navigator.of(context).pop(),
      builder: (context, state) {
        final deleting = state.isDeletingAccount;
        return PopScope(
          // ปิดกลางทางไม่ได้หยุดการลบ ปล่อยให้ผู้ใช้เห็นผลก่อน
          canPop: !deleting,
          child: SheetShell(
            title: 'ลบบัญชี',
            accent: spaceAccent,
            bottomBar: _step == _Step.explain
                ? _ActionBar(
                    secondaryLabel: 'ยกเลิก',
                    onSecondary: () => Navigator.of(context).pop(),
                    primaryLabel: 'ต่อไป',
                    onPrimary: () => _goTo(_Step.confirm),
                  )
                : _ActionBar(
                    secondaryLabel: 'ย้อนกลับ',
                    onSecondary: deleting ? null : () => _goTo(_Step.explain),
                    primaryLabel: deleting
                        ? 'กำลังลบบัญชี…'
                        : _attempted && state.status == AuthActionStatus.error
                        ? 'ลองอีกครั้ง'
                        : 'ลบบัญชีถาวร',
                    busy: deleting,
                    danger: true,
                    onPrimary: _understood && state.canDeleteAccount
                        ? _delete
                        : null,
                  ),
            children: [
              _StepTransition(
                child: _step == _Step.explain
                    ? const _Explanation(key: ValueKey(_Step.explain))
                    : _Confirmation(
                        key: const ValueKey(_Step.confirm),
                        state: state,
                        understood: _understood,
                        showFailure: _attempted,
                        onUnderstood: deleting
                            ? null
                            : (value) => setState(() => _understood = value),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// เครื่องอื่นออกจากระบบเองตาม spec-auth
/// แถวที่ซิงก์ลงไปแล้วค้างอยู่บนเครื่องนั้นโดยไม่มีใครเห็น
const _syncedElsewhere =
    'ข้อมูลที่เคยซิงก์ลงเครื่องอื่น '
    'เครื่องนั้นจะออกจากระบบเองและไม่แสดงข้อมูลนี้อีก';

/// เฟดระหว่างขั้น ลดการเคลื่อนไหวแล้วเปลี่ยนทันที
///
/// AnimatedSwitcher ที่ตั้งเวลาเป็นศูนย์ยังค้างขั้นเดิมไว้อีกหนึ่งเฟรม
class _StepTransition extends StatelessWidget {
  const _StepTransition({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: child,
    );
  }
}

class _Explanation extends StatelessWidget {
  const _Explanation({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FactList(
          title: 'สิ่งที่จะถูกลบถาวร',
          danger: true,
          items: [
            'บัญชี ChronoShift ที่เข้าสู่ระบบอยู่',
            'Project, Task, Event และ Subscription ของบัญชีนี้บน cloud',
            'ข้อมูลของบัญชีนี้บนเครื่องนี้',
          ],
        ),
        SizedBox(height: 16),
        _FactList(
          title: 'สิ่งที่ไม่ถูกลบ',
          items: [
            'ข้อมูล Guest และบัญชีอื่นบนเครื่องนี้',
            'บัญชี Google ของคุณ',
            _syncedElsewhere,
          ],
        ),
        SizedBox(height: 18),
        _ExportOffer(),
      ],
    );
  }
}

class _FactList extends StatelessWidget {
  const _FactList({
    required this.title,
    required this.items,
    this.danger = false,
  });

  final String title;
  final List<String> items;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          // Android ประกาศ heading จาก headingLevel เท่านั้น
          // flag header ใช้กับ iOS
          headingLevel: 2,
          child: Text(
            title,
            style: text.titleMedium!.copyWith(
              color: danger ? t.statusOverdueFg : t.ink,
            ),
          ),
        ),
        const SizedBox(height: 6),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: MergeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Icon(
                      danger
                          ? Icons.remove_circle_outline
                          : Icons.check_rounded,
                      size: 16,
                      color: danger ? t.statusOverdueFg : t.ink2,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item,
                      style: text.bodyMedium!.copyWith(color: t.ink2),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ExportOffer extends StatelessWidget {
  const _ExportOffer();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: t.surfaceOf(spaceAccent),
        borderRadius: BorderRadius.circular(radiusButton),
      ),
      child: BlocBuilder<ExportCubit, ExportState>(
        builder: (context, state) {
          final exporting = state.status == ExportStatus.exporting;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'เก็บสำเนาไว้ก่อนไหม?',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'ส่งออกข้อมูลของบัญชีนี้เป็นไฟล์ JSON '
                'แล้วนำเข้าใหม่ได้ภายหลัง แม้จะใช้แบบ Guest',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall!.copyWith(color: t.ink2),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: exporting
                    ? null
                    : () {
                        hapticSelect(context);
                        final cubit = context.read<ExportCubit>();
                        unawaited(
                          runAndReportOutsideSheet(
                            context,
                            () async => (await cubit.export()).message,
                          ),
                        );
                      },
                icon: exporting
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.ios_share_rounded),
                label: Text(exporting ? 'กำลังส่งออกข้อมูล…' : 'ส่งออกข้อมูล'),
              ),
              if (state.message != null) ...[
                const SizedBox(height: 10),
                SheetStatusMessage(
                  state.message!,
                  isError: state.status == ExportStatus.failure,
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Confirmation extends StatelessWidget {
  const _Confirmation({
    required this.state,
    required this.understood,
    required this.showFailure,
    required this.onUnderstood,
    super.key,
  });

  final AuthState state;
  final bool understood;
  final bool showFailure;
  final ValueChanged<bool>? onUnderstood;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final offline = state.isOffline;
    final failure = showFailure && state.status == AuthActionStatus.error
        ? state.message
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          headingLevel: 2,
          child: Text('ยืนยันการลบบัญชี', style: text.titleMedium),
        ),
        const SizedBox(height: 6),
        Text(
          'ลบแล้วกู้คืนไม่ได้ บัญชีและข้อมูลของบัญชีนี้ทั้งบน cloud '
          'และบนเครื่องนี้จะหายทันที แอปจะกลับไปใช้แบบ Guest',
          style: text.bodyMedium!.copyWith(color: t.ink2),
        ),
        const SizedBox(height: 10),
        // ListTile วาดพื้นและคลื่นแตะบน Material ที่อยู่ใกล้สุด
        // ตัว sheet เป็น Container สีทึบ ไม่มีชั้นนี้คลื่นแตะจะไม่ขึ้น
        Material(
          type: MaterialType.transparency,
          child: CheckboxListTile(
            value: understood,
            onChanged: onUnderstood == null
                ? null
                : (value) => onUnderstood!(value ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            title: Text(
              'ฉันเข้าใจว่าบัญชีและข้อมูลจะถูกลบถาวร',
              style: text.bodyMedium,
            ),
          ),
        ),
        if (offline) ...[
          const SizedBox(height: 8),
          const SheetStatusMessage(
            'ออฟไลน์อยู่ ต้องเชื่อมต่ออินเทอร์เน็ตก่อนจึงจะลบบัญชีได้',
            isError: true,
          ),
        ],
        if (failure != null) ...[
          const SizedBox(height: 8),
          SheetStatusMessage(failure, isError: true),
        ],
      ],
    );
  }
}

/// แถบล่าง: ปุ่มรองทางซ้าย ปุ่มหลักทางขวา
class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.secondaryLabel,
    required this.onSecondary,
    required this.primaryLabel,
    required this.onPrimary,
    this.busy = false,
    this.danger = false,
  });

  final String secondaryLabel;
  final VoidCallback? onSecondary;
  final String primaryLabel;
  final VoidCallback? onPrimary;
  final bool busy;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return sheetBarTextScale(
      child: Padding(
        padding: EdgeInsets.fromLTRB(18, 10, 18, sheetBarBottomInset(context)),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onSecondary,
                child: Text(secondaryLabel),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                style: danger
                    ? FilledButton.styleFrom(
                        backgroundColor: t.statusOverdueFill,
                        foregroundColor: t.inkOnAccent,
                      )
                    : null,
                onPressed: onPrimary,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (busy) ...[
                      SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: t.ink3,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      // ปุ่มครึ่งแถบ ถ้าขึ้นบรรทัดใหม่คำไทยจะหักกลางคำ
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(primaryLabel),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
