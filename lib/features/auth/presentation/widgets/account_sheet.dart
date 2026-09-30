import 'dart:async';

import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:chronoshifts/features/sync/presentation/sync_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

Future<void> openAccountSheet(BuildContext context) => showAppSheet<void>(
  context: context,
  builder: (_) => const AccountSheet(),
);

class AccountSheet extends StatelessWidget {
  const AccountSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        final user = state.user;
        return SheetShell(
          title: 'บัญชี',
          accent: spaceAccent,
          bottomBar: Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('กลับ'),
            ),
          ),
          children: [
            if (user == null) ...[
              const _GuestIntro(),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: state.status == AuthActionStatus.signingIn
                      ? null
                      : () => unawaited(
                          context.read<AuthCubit>().signInWithGoogle(),
                        ),
                  icon: state.status == AuthActionStatus.signingIn
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.login_rounded),
                  label: Text(
                    state.status == AuthActionStatus.signingIn
                        ? 'กำลังเข้าสู่ระบบ…'
                        : 'เข้าสู่ระบบด้วย Google',
                  ),
                ),
              ),
              if (state.message != null) ...[
                const SizedBox(height: 12),
                _Feedback(message: state.message!),
              ],
            ] else ...[
              _ProfileHeader(
                name: user.displayLabel,
                email: user.email,
                avatarUrl: user.avatarUrl,
              ),
              const SizedBox(height: 18),
              if (!state.needsGuestDecision) ...[
                const _SyncSection(),
                const SizedBox(height: 18),
              ],
              if (state.needsGuestDecision)
                _GuestClaimDecision(state: state)
              else
                Text(
                  'ข้อมูลบัญชีเป็นแบบอ่านอย่างเดียวในเวอร์ชันนี้',
                  style: Theme.of(context).textTheme.bodySmall!.copyWith(
                    color: context.tokens.ink2,
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _SyncSection extends StatelessWidget {
  const _SyncSection();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SyncCubit, SyncState>(
      builder: (context, state) {
        final syncing = state.status == SyncStatus.syncing;
        final failed = state.status == SyncStatus.failed;
        final last = state.lastSuccessAt?.toLocal();
        final lastText = last == null
            ? 'ซิงก์ล่าสุด ยังไม่เคย'
            : 'ซิงก์ล่าสุด ${last.day.toString().padLeft(2, '0')}/'
                  '${last.month.toString().padLeft(2, '0')}/${last.year} '
                  '${last.hour.toString().padLeft(2, '0')}:'
                  '${last.minute.toString().padLeft(2, '0')}';
        return Semantics(
          container: true,
          label: 'สถานะซิงก์',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(lastText, style: Theme.of(context).textTheme.bodySmall),
              if (syncing) ...[
                const SizedBox(height: 8),
                Semantics(
                  liveRegion: true,
                  child: const Text('กำลังซิงก์…'),
                ),
              ],
              if (failed) ...[
                const SizedBox(height: 8),
                Semantics(
                  liveRegion: true,
                  child: const Text('ซิงก์ไม่สำเร็จ · ลองอีกครั้ง'),
                ),
              ],
              if (state.rejected > 0) ...[
                const SizedBox(height: 8),
                Text('ซิงก์ไม่สำเร็จบางรายการ · ${state.rejected} รายการ'),
              ],
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: syncing
                    ? null
                    : () => unawaited(context.read<SyncCubit>().syncNow()),
                icon: syncing
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.sync_rounded),
                label: const Text('ซิงก์ตอนนี้'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _GuestClaimDecision extends StatelessWidget {
  const _GuestClaimDecision({required this.state});

  final AuthState state;

  @override
  Widget build(BuildContext context) {
    final user = state.user!;
    final summary = state.guestData;
    final isChecking = state.status == AuthActionStatus.checkingGuestData;
    final isClaiming = state.status == AuthActionStatus.claiming;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.tokens.surfaceOf(spaceAccent),
        borderRadius: BorderRadius.circular(radiusButton),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'เชื่อมข้อมูล Guest กับบัญชีนี้ไหม?',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          if (isChecking)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: CircularProgressIndicator(),
              ),
            )
          else if (summary != null)
            Text(
              'พบข้อมูล Guest ${summary.total} รายการบนเครื่อง '
              'หากเชื่อม ข้อมูลทั้งหมดจะเป็นของ ${user.displayLabel} '
              '(${user.email}).',
              style: Theme.of(context).textTheme.bodySmall!.copyWith(
                color: context.tokens.ink2,
              ),
            )
          else
            Text(
              'ยังตรวจสอบข้อมูล Guest ไม่สำเร็จ ข้อมูล Guest '
              'ยังเป็นชุดที่ใช้งานอยู่จนกว่าคุณจะลองใหม่หรือข้ามการเชื่อม',
              style: Theme.of(context).textTheme.bodySmall!.copyWith(
                color: context.tokens.ink2,
              ),
            ),
          const SizedBox(height: 12),
          if (summary != null)
            FilledButton(
              onPressed: isClaiming
                  ? null
                  : () => unawaited(
                      context.read<AuthCubit>().claimGuestData(),
                    ),
              child: Text(
                isClaiming ? 'กำลังเชื่อมข้อมูล…' : 'เชื่อมข้อมูล Guest',
              ),
            )
          else if (!isChecking)
            FilledButton(
              onPressed: () => unawaited(
                context.read<AuthCubit>().retryGuestDataInspection(),
              ),
              child: const Text('ลองตรวจสอบอีกครั้ง'),
            ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: isClaiming || isChecking
                ? null
                : context.read<AuthCubit>().declineGuestData,
            child: const Text('ใช้บัญชีโดยไม่เชื่อมข้อมูล'),
          ),
          if (state.message != null) ...[
            const SizedBox(height: 10),
            _Feedback(message: state.message!),
          ],
        ],
      ),
    );
  }
}

class _GuestIntro extends StatelessWidget {
  const _GuestIntro();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: t.surfaceOf(spaceAccent),
        borderRadius: BorderRadius.circular(radiusButton),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ใช้แบบ Guest ต่อได้เต็มรูปแบบ',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            'การเข้าสู่ระบบเป็นตัวเลือก และจะไม่อัปโหลดข้อมูล '
            'Project, Task, Event หรือ Subscription ในขั้นตอนนี้',
            style: Theme.of(
              context,
            ).textTheme.bodySmall!.copyWith(color: t.ink2),
          ),
        ],
      ),
    );
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      message,
      style: Theme.of(context).textTheme.bodySmall!.copyWith(
        color: context.tokens.ink2,
      ),
    ),
  );
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.name,
    required this.email,
    required this.avatarUrl,
  });

  final String name;
  final String email;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _Avatar(name: name, avatarUrl: avatarUrl),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: Theme.of(context).textTheme.titleMedium),
              if (email.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  email,
                  style: Theme.of(context).textTheme.bodySmall!.copyWith(
                    color: context.tokens.ink2,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.avatarUrl});

  final String name;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    final url = avatarUrl;
    final fallback = CircleAvatar(
      radius: 26,
      backgroundColor: context.tokens.surfaceOf(spaceAccent),
      foregroundColor: context.tokens.inkOf(spaceAccent),
      child: Text(name.trim().isEmpty ? 'บ' : name.trim().characters.first),
    );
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
