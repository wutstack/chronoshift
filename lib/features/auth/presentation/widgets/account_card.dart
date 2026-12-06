import 'dart:async';
import 'dart:math' as math;

import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/settings_row.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:chronoshifts/features/auth/domain/auth_session.dart';
import 'package:chronoshifts/features/auth/domain/auth_user.dart';
import 'package:chronoshifts/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:chronoshifts/features/auth/presentation/widgets/account_sheet.dart';
import 'package:chronoshifts/features/sync/presentation/last_sync_text.dart';
import 'package:chronoshifts/features/sync/presentation/sync_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// การ์ดบัญชีบนหน้าตั้งค่า (artboard "ตั้งค่า (ใหม่ · หน้าเต็ม)")
///
/// User: รูป ชื่อ อีเมล และแถวซิงก์ · Guest: ปุ่มเข้าสู่ระบบ ไม่มีแถวซิงก์
/// แตะหัวการ์ดเปิดแผงบัญชีเดิม ซึ่งมีการเชื่อมข้อมูล Guest และลบบัญชี
/// ปุ่มออกจากระบบอยู่ท้ายหน้า ([SignOutButton])
class AccountCard extends StatelessWidget {
  const AccountCard({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        final user = state.user;
        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: t.surface,
            borderRadius: BorderRadius.circular(radiusTile),
            boxShadow: t.shadowCard,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: user == null
                ? _guest(context, state)
                : _user(context, state, user),
          ),
        );
      },
    );
  }

  List<Widget> _guest(BuildContext context, AuthState state) {
    final signingIn = state.status == AuthActionStatus.signingIn;
    final subtitle = state.sessionStatus == AppAuthSessionStatus.revoked
        ? 'ต้องเข้าสู่ระบบอีกครั้งเพื่อเข้าถึงข้อมูลของบัญชีเดิม'
        : 'เข้าสู่ระบบด้วย Google ได้ตามต้องการ';
    // ข้อความของเซสชันที่หมดอายุอยู่ในบรรทัดรองแล้ว ที่เหลือคือผลของการกด
    // เข้าสู่ระบบจากการ์ดนี้
    final feedback =
        state.status == AuthActionStatus.cancelled ||
            state.status == AuthActionStatus.error
        ? state.message
        : null;

    return [
      _AccountHeader(
        leading: const _GuestAvatar(),
        title: 'Guest',
        subtitle: subtitle,
        semanticValue: 'Guest · $subtitle',
      ),
      const SizedBox(height: 14),
      FilledButton.icon(
        style: accentPillButton(context),
        onPressed: signingIn
            ? null
            : () {
                hapticSelect(context);
                unawaited(context.read<AuthCubit>().signInWithGoogle());
              },
        icon: signingIn
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.login_rounded),
        label: Text(signingIn ? 'กำลังเข้าสู่ระบบ…' : 'เข้าสู่ระบบ'),
      ),
      if (feedback != null) ...[
        const SizedBox(height: 10),
        SheetStatusMessage(
          feedback,
          isError: state.status == AuthActionStatus.error,
        ),
      ],
    ];
  }

  List<Widget> _user(BuildContext context, AuthState state, AppAuthUser user) {
    // ข้อผิดพลาดของการออกจากระบบขึ้นใต้ปุ่มท้ายหน้า ที่นี่เหลือข้อความบอก
    // สถานะ เช่น ออฟไลน์อยู่ ซึ่งต้องรู้ก่อนกดซิงก์
    final info = state.status == AuthActionStatus.error ? null : state.message;

    return [
      _UserHeader(user: user),
      if (state.needsGuestDecision) ...[
        const SizedBox(height: 10),
        SettingsRow(
          icon: Icons.link_rounded,
          label: 'เชื่อมข้อมูล Guest',
          // ตรวจไม่สำเร็จยังไม่มีอะไรให้ตัดสินใจ สิ่งเดียวที่ทำได้คือลองใหม่
          subtitle:
              state.status == AuthActionStatus.error && state.guestData == null
              ? 'ตรวจสอบข้อมูล Guest ไม่สำเร็จ แตะเพื่อลองใหม่'
              : 'ตัดสินใจก่อนว่าจะเชื่อมข้อมูล Guest กับบัญชีนี้หรือไม่',
          onTap: () => unawaited(openAccountSheet(context)),
        ),
      ] else ...[
        const SizedBox(height: 14),
        const _SyncRow(),
        if (info != null) ...[
          const SizedBox(height: 10),
          SheetStatusMessage(info),
        ],
      ],
    ];
  }
}

/// ปุ่มพื้นทึบสี Space ทรงเม็ดยา เช่น "ซิงก์ตอนนี้" และ "เข้าสู่ระบบ"
ButtonStyle accentPillButton(BuildContext context) => FilledButton.styleFrom(
  backgroundColor: spaceAccent.hex,
  foregroundColor: context.tokens.inkOnAccent,
  padding: const EdgeInsets.symmetric(horizontal: 16),
  minimumSize: const Size(0, 44),
  tapTargetSize: MaterialTapTargetSize.padded,
  shape: const StadiumBorder(),
);

/// หัวการ์ด: รูป ชื่อ บรรทัดรอง และลูกศร แตะแล้วเปิดแผงบัญชี
class _AccountHeader extends StatelessWidget {
  const _AccountHeader({
    required this.title,
    required this.subtitle,
    required this.semanticValue,
    this.leading,
    this.subtitleMaxLines,
  });

  final Widget? leading;
  final String title;
  final String? subtitle;
  final int? subtitleMaxLines;

  /// ตัวแถวตัดข้อความได้ แต่ screen reader ต้องได้ยินครบ
  final String semanticValue;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    void open() => unawaited(openAccountSheet(context));

    return Semantics(
      button: true,
      label: 'บัญชี',
      value: semanticValue,
      onTap: open,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(radiusInput),
          onTap: open,
          child: MinTapTarget(
            child: Row(
              children: [
                if (leading case final leading?) ...[
                  leading,
                  const SizedBox(width: _avatarGap),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleMedium,
                      ),
                      if (subtitle case final subtitle?) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: subtitleMaxLines,
                          overflow: subtitleMaxLines == null
                              ? null
                              : TextOverflow.ellipsis,
                          style: text.bodySmall!.copyWith(color: t.ink2),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right_rounded, size: 20, color: t.ink3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ขนาดรูปบัญชี
const _avatarSize = 52.0;
const _avatarGap = 14.0;

/// ลูกศรท้ายหัวการ์ดกับระยะห่างจากข้อความ
const _chevronRoom = 28.0;

class _UserHeader extends StatelessWidget {
  const _UserHeader({required this.user});

  final AppAuthUser user;

  @override
  Widget build(BuildContext context) {
    final name = user.displayLabel;
    final email = user.email;
    // บัญชีที่ไม่มีชื่อ ชื่อคืออีเมล ไม่ต้องแสดงซ้ำสองบรรทัด
    final showEmail = email.isNotEmpty && name != email;

    return LayoutBuilder(
      builder: (context, constraints) {
        final style = Theme.of(context).textTheme.bodySmall!;
        final room =
            constraints.maxWidth - _avatarSize - _avatarGap - _chevronRoom;
        // ตัวอักษรใหญ่ รูปถอยให้อีเมลอ่านครบ ยังไม่พอให้ขึ้นบรรทัดใหม่หลัง @
        final emailFits =
            !showEmail || singleLineWidth(context, email, style) <= room;

        return _AccountHeader(
          // ตัวอักษรแรกบนสี Space ตาม spec รูปของ Google อยู่ในแผงบัญชี
          leading: emailFits
              ? AccountAvatar(name: name, avatarUrl: null, solid: true)
              : null,
          title: name,
          subtitle: !showEmail
              ? null
              : emailFits
              ? email
              : email.replaceFirst('@', '@\u200B'),
          subtitleMaxLines: 2,
          semanticValue: email.isEmpty || !showEmail ? name : '$name $email',
        );
      },
    );
  }
}

class _GuestAvatar extends StatelessWidget {
  const _GuestAvatar();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      width: _avatarSize,
      height: _avatarSize,
      decoration: BoxDecoration(color: t.sunk, shape: BoxShape.circle),
      child: Icon(Icons.person_outline_rounded, size: 26, color: t.ink2),
    );
  }
}

/// แถว "ซิงก์ล่าสุด …" กับปุ่ม "ซิงก์ตอนนี้" และทุกสถานะของ [SyncCubit]
class _SyncRow extends StatelessWidget {
  const _SyncRow();

  static const _label = 'ซิงก์ตอนนี้';
  static const _tileSize = 36.0;
  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;

    return BlocBuilder<SyncCubit, SyncState>(
      builder: (context, state) {
        final syncing = state.status == SyncStatus.syncing;
        final titleStyle = text.bodyLarge!;
        final whenStyle = text.bodySmall!.copyWith(color: t.ink2);
        final when = lastSyncText(state.lastSuccessAt);
        final mark = t.accentInk(spaceAccent);

        final tile = Container(
          width: _tileSize,
          height: _tileSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: t.sunk,
            borderRadius: BorderRadius.circular(radiusIconTile),
          ),
          // วงหมุนอยู่ในกล่องไอคอน ปุ่มจึงกว้างเท่าเดิมทุกสถานะ
          child: syncing
              ? SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: mark),
                )
              : Icon(Icons.sync_rounded, size: 20, color: mark),
        );
        final texts = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ซิงก์ล่าสุด', style: titleStyle),
            const SizedBox(height: 1),
            Text(when, style: whenStyle),
          ],
        );
        final button = FilledButton(
          style: accentPillButton(context),
          onPressed: syncing
              ? null
              : () => unawaited(context.read<SyncCubit>().syncNow()),
          child: const Text(_label),
        );

        return Semantics(
          container: true,
          label: 'สถานะซิงก์',
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            decoration: BoxDecoration(
              color: t.inset,
              borderRadius: BorderRadius.circular(radiusButton),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final buttonWidth =
                        singleLineWidth(context, _label, text.labelLarge!) + 32;
                    final textRoom =
                        constraints.maxWidth -
                        _tileSize -
                        _gap * 2 -
                        buttonWidth;
                    final textWidth = math.max(
                      singleLineWidth(context, 'ซิงก์ล่าสุด', titleStyle),
                      singleLineWidth(context, when, whenStyle),
                    );
                    final head = [
                      tile,
                      const SizedBox(width: _gap),
                      Expanded(child: texts),
                    ];
                    // ไม่พอวางปุ่มข้างข้อความ ปุ่มลงไปเต็มแถวข้างล่าง
                    // ดีกว่าบีบข้อความจนวันที่หักกลางคำ
                    if (textRoom >= textWidth) {
                      return Row(
                        children: [
                          ...head,
                          const SizedBox(width: _gap),
                          button,
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(children: head),
                        const SizedBox(height: 10),
                        button,
                      ],
                    );
                  },
                ),
                if (syncing) ...[
                  const SizedBox(height: 10),
                  const SheetStatusMessage('กำลังซิงก์…'),
                ],
                if (state.status == SyncStatus.failed) ...[
                  const SizedBox(height: 10),
                  const SheetStatusMessage(
                    'ซิงก์ไม่สำเร็จ · ลองอีกครั้ง',
                    isError: true,
                  ),
                ],
                if (state.rejected > 0) ...[
                  const SizedBox(height: 10),
                  SheetStatusMessage(
                    'ซิงก์ไม่สำเร็จบางรายการ · ${state.rejected} รายการ',
                    isError: true,
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// ปุ่ม "ออกจากระบบ" เต็มความกว้างท้ายหน้าตั้งค่า มีเฉพาะ User
///
/// ไม่มีระหว่างรอตัดสินใจเชื่อมข้อมูล Guest เพราะข้อมูลบนจอยังเป็นของ Guest
class SignOutButton extends StatelessWidget {
  const SignOutButton({this.padding = EdgeInsets.zero, super.key});

  /// ระยะรอบปุ่ม ใช้เฉพาะตอนที่ปุ่มแสดง
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        if (state.user == null || state.needsGuestDecision) {
          return const SizedBox.shrink();
        }
        final busy = state.status == AuthActionStatus.signingOut;
        final onTap = busy ? null : () => unawaited(_confirm(context));
        final error = state.status == AuthActionStatus.error
            ? state.message
            : null;

        return Padding(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                button: true,
                enabled: !busy,
                label: 'ออกจากระบบ',
                onTap: onTap,
                excludeSemantics: true,
                child: Material(
                  color: t.statusOverdueBg,
                  borderRadius: BorderRadius.circular(radiusButton),
                  child: InkWell(
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(radiusButton),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 56),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (busy)
                              SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: t.statusOverdueFg,
                                ),
                              )
                            else
                              Icon(
                                Icons.logout_rounded,
                                size: 20,
                                color: t.statusOverdueFg,
                              ),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                'ออกจากระบบ',
                                style: Theme.of(context).textTheme.titleSmall!
                                    .copyWith(color: t.statusOverdueFg),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 10),
                SheetStatusMessage(error, isError: true),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirm(BuildContext context) async {
    hapticSelect(context);
    final confirmed = await showDialog<bool>(
      context: context,
      animationStyle: modalAnimation(context),
      builder: (dialogContext) => AlertDialog(
        title: const Text('ออกจากระบบ?'),
        content: const Text(
          'แอปจะกลับไปใช้ข้อมูลของ Guest '
          'แต่ข้อมูลในเครื่องของบัญชีนี้จะยังอยู่ครบ',
        ),
        actions: [
          Semantics(
            button: true,
            label: 'ยกเลิก',
            onTap: () => Navigator.of(dialogContext).pop(false),
            excludeSemantics: true,
            child: TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('ยกเลิก'),
            ),
          ),
          Semantics(
            button: true,
            label: 'ออกจากระบบ',
            onTap: () => Navigator.of(dialogContext).pop(true),
            excludeSemantics: true,
            child: FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('ออกจากระบบ'),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<AuthCubit>().signOut();
    }
  }
}
