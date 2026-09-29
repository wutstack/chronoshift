import 'dart:async';

import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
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
          return _ActionRow(
            icon: Icons.account_circle_outlined,
            label: 'บัญชี',
            subtitle: needsSignInAgain
                ? 'ต้องเข้าสู่ระบบอีกครั้งเพื่อเข้าถึงข้อมูลของบัญชีเดิม'
                : 'Guest · เข้าสู่ระบบด้วย Google ได้ตามต้องการ',
            onTap: () => unawaited(openAccountSheet(context)),
            trailing: const Icon(Icons.chevron_right_rounded),
          );
        }

        if (state.needsGuestDecision) {
          return _ActionRow(
            icon: Icons.link_rounded,
            label: 'เชื่อมข้อมูล Guest',
            subtitle: 'ตัดสินใจก่อนว่าจะเชื่อมข้อมูล Guest กับบัญชีนี้หรือไม่',
            onTap: () => unawaited(openAccountSheet(context)),
            trailing: const Icon(Icons.chevron_right_rounded),
          );
        }

        final isSigningOut = state.status == AuthActionStatus.signingOut;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              button: true,
              label: 'บัญชี',
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => unawaited(openAccountSheet(context)),
                child: MinTapTarget(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        _Avatar(
                          name: user.displayLabel,
                          avatarUrl: user.avatarUrl,
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.displayLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              if (user.email.isNotEmpty)
                                Text(
                                  user.email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall!
                                      .copyWith(color: context.tokens.ink2),
                                ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            _ActionRow(
              icon: Icons.logout_rounded,
              label: 'ออกจากระบบ',
              subtitle: 'ข้อมูลในเครื่องของบัญชีนี้จะไม่ถูกลบ',
              danger: true,
              onTap: isSigningOut
                  ? null
                  : () => unawaited(_confirmSignOut(context)),
              trailing: isSigningOut
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.chevron_right_rounded),
            ),
            if (state.message != null) ...[
              const SizedBox(height: 8),
              Semantics(
                liveRegion: true,
                child: Text(
                  state.message!,
                  style: Theme.of(context).textTheme.labelSmall!.copyWith(
                    color: state.status == AuthActionStatus.error
                        ? Theme.of(context).colorScheme.error
                        : context.tokens.ink2,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    hapticSelect(context);
    final confirmed = await showDialog<bool>(
      context: context,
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
            excludeSemantics: true,
            child: TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('ยกเลิก'),
            ),
          ),
          Semantics(
            button: true,
            label: 'ออกจากระบบ',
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

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.label,
    required this.trailing,
    this.subtitle,
    this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final Widget trailing;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final foreground = danger ? Theme.of(context).colorScheme.error : t.ink;
    return Semantics(
      button: onTap != null,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: MinTapTarget(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 11),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: danger
                        ? Theme.of(context).colorScheme.errorContainer
                        : t.inset,
                    borderRadius: BorderRadius.circular(radiusInput),
                  ),
                  child: Icon(icon, size: 18, color: foreground),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                          color: foreground,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: Theme.of(
                            context,
                          ).textTheme.labelSmall!.copyWith(color: t.ink2),
                        ),
                    ],
                  ),
                ),
                trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.avatarUrl});

  final String name;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    final fallback = CircleAvatar(
      radius: 26,
      backgroundColor: context.tokens.surfaceOf(spaceAccent),
      foregroundColor: context.tokens.inkOf(spaceAccent),
      child: Text(name.trim().isEmpty ? 'บ' : name.trim().characters.first),
    );
    final url = avatarUrl;
    return Semantics(
      image: true,
      label: 'รูปบัญชีของ $name',
      excludeSemantics: true,
      child: url == null || url.isEmpty
          ? fallback
          : ClipOval(
              child: Image.network(
                url,
                width: 52,
                height: 52,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => fallback,
              ),
            ),
    );
  }
}
