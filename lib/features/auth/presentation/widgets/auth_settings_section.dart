import 'dart:async';

import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/settings_row.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:chronoshifts/features/auth/domain/auth_session.dart';
import 'package:chronoshifts/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:chronoshifts/features/auth/presentation/widgets/account_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AuthSettingsSection extends StatelessWidget {
  const AuthSettingsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        final user = state.user;
        if (user == null) {
          final needsSignInAgain =
              state.sessionStatus == AppAuthSessionStatus.revoked;
          return SettingsRow(
            icon: Icons.account_circle_outlined,
            label: 'บัญชี',
            subtitle: needsSignInAgain
                ? 'ต้องเข้าสู่ระบบอีกครั้งเพื่อเข้าถึงข้อมูลของบัญชีเดิม'
                : 'Guest · เข้าสู่ระบบด้วย Google ได้ตามต้องการ',
            onTap: () => unawaited(openAccountSheet(context)),
          );
        }

        if (state.needsGuestDecision) {
          return SettingsRow(
            icon: Icons.link_rounded,
            label: 'เชื่อมข้อมูล Guest',
            // ตรวจไม่สำเร็จยังไม่มีอะไรให้ตัดสินใจ สิ่งเดียวที่ทำได้คือลองใหม่
            subtitle:
                state.status == AuthActionStatus.error &&
                    state.guestData == null
                ? 'ตรวจสอบข้อมูล Guest ไม่สำเร็จ แตะเพื่อลองใหม่'
                : 'ตัดสินใจก่อนว่าจะเชื่อมข้อมูล Guest กับบัญชีนี้หรือไม่',
            onTap: () => unawaited(openAccountSheet(context)),
          );
        }

        final isSigningOut = state.status == AuthActionStatus.signingOut;
        final emailFits = _emailFitsBesideAvatar(context, user.email);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              button: true,
              label: 'บัญชี',
              // ตัวแถวตัดอีเมลได้ แต่ screen reader ต้องรู้ว่าบัญชีไหน
              value: user.email.isEmpty
                  ? user.displayLabel
                  : '${user.displayLabel} ${user.email}',
              onTap: () => unawaited(openAccountSheet(context)),
              excludeSemantics: true,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: BorderRadius.circular(radiusInput),
                  onTap: () => unawaited(openAccountSheet(context)),
                  child: MinTapTarget(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          // ตัวอักษรใหญ่ รูปถอยให้อีเมลอ่านครบ
                          if (emailFits) ...[
                            AccountAvatar(
                              name: user.displayLabel,
                              avatarUrl: user.avatarUrl,
                            ),
                            const SizedBox(width: 13),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.displayLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                if (user.email.isNotEmpty)
                                  Text(
                                    // ยังไม่พอ ให้ขึ้นบรรทัดใหม่หลัง @
                                    emailFits
                                        ? user.email
                                        : user.email.replaceFirst(
                                            '@',
                                            '@\u200B',
                                          ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall!
                                        .copyWith(color: context.tokens.ink2),
                                  ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: context.tokens.ink3,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SettingsRow(
              icon: Icons.logout_rounded,
              label: 'ออกจากระบบ',
              subtitle: 'ข้อมูลในเครื่องของบัญชีนี้จะไม่ถูกลบ',
              danger: true,
              busy: isSigningOut,
              onTap: isSigningOut
                  ? null
                  : () => unawaited(_confirmSignOut(context)),
            ),
            if (state.message != null) ...[
              const SizedBox(height: 8),
              SheetStatusMessage(
                state.message!,
                isError: state.status == AuthActionStatus.error,
              ),
            ],
          ],
        );
      },
    );
  }

  /// ที่ว่างของข้อความข้างรูป เมื่อหักขอบแผง รูป และลูกศร
  bool _emailFitsBesideAvatar(BuildContext context, String email) {
    final room = MediaQuery.sizeOf(context).width - 44 - 65 - 24;
    final style = Theme.of(context).textTheme.bodySmall!;
    return singleLineWidth(context, email, style) <= room;
  }

  Future<void> _confirmSignOut(BuildContext context) async {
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
