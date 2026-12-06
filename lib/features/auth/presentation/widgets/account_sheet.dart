import 'dart:async';

import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/settings_row.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:chronoshifts/features/auth/domain/auth_user.dart';
import 'package:chronoshifts/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:chronoshifts/features/auth/presentation/widgets/delete_account_sheet.dart';
import 'package:chronoshifts/features/sync/presentation/last_sync_text.dart';
import 'package:chronoshifts/features/sync/presentation/sync_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

Future<void> openAccountSheet(BuildContext context) {
  clearStaleAuthFeedback(context);
  return showAppSheet<void>(
    context: context,
    builder: (_) => const AccountSheet(),
  );
}

/// ผลของการกระทำครั้งก่อน เช่น เข้าสู่ระบบไม่สำเร็จ ไม่ควรค้างมาถึงตอนเปิดใหม่
/// ส่วนข้อความที่บอกสถานะปัจจุบัน เช่น ออฟไลน์หรือเซสชันหมดอายุ ต้องอยู่ต่อ
void clearStaleAuthFeedback(BuildContext context) {
  final auth = context.read<AuthCubit>();
  final status = auth.state.status;
  if (status == AuthActionStatus.error ||
      status == AuthActionStatus.cancelled) {
    auth.clearFeedback();
  }
}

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
          bottomBar: const SheetCloseBar(label: 'กลับ'),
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
                SheetStatusMessage(
                  state.message!,
                  isError: state.status == AuthActionStatus.error,
                ),
              ],
            ] else ...[
              _ProfileHeader(
                name: user.displayLabel,
                email: user.email,
                avatarUrl: user.avatarUrl,
              ),
              // เช่น ออฟไลน์อยู่ ต้องรู้ก่อนกดซิงก์ ไม่ใช่รู้หลังซิงก์ไม่สำเร็จ
              if (!state.needsGuestDecision && state.message != null) ...[
                const SizedBox(height: 12),
                SheetStatusMessage(
                  state.message!,
                  isError: state.status == AuthActionStatus.error,
                ),
              ],
              const SizedBox(height: 18),
              if (!state.needsGuestDecision) ...[
                const _SyncSection(),
                const SizedBox(height: 18),
              ],
              if (state.needsGuestDecision)
                _GuestClaimDecision(state: state)
              else ...[
                Text(
                  'ข้อมูลบัญชีเป็นแบบอ่านอย่างเดียวในเวอร์ชันนี้',
                  style: Theme.of(context).textTheme.bodySmall!.copyWith(
                    color: context.tokens.ink2,
                  ),
                ),
                const SizedBox(height: 18),
                _DeleteAccountRow(state: state),
              ],
            ],
          ],
        );
      },
    );
  }
}

class _DeleteAccountRow extends StatelessWidget {
  const _DeleteAccountRow({required this.state});

  final AuthState state;

  @override
  Widget build(BuildContext context) {
    final deleting = state.isDeletingAccount;
    return SettingsRow(
      icon: Icons.delete_forever_outlined,
      label: 'ลบบัญชี',
      // ใช้ไม่ได้ต้องบอกเหตุผลบนแถวเลย ไม่ใช่ให้กดแล้วค่อยรู้
      subtitle: state.isOffline
          ? 'ออฟไลน์อยู่ ต้องเชื่อมต่ออินเทอร์เน็ตก่อนจึงจะลบบัญชีได้'
          : 'ลบบัญชีและข้อมูลของบัญชีนี้ถาวร',
      danger: true,
      busy: deleting,
      onTap: state.canDeleteAccount
          ? () {
              hapticSelect(context);
              unawaited(openDeleteAccountSheet(context));
            }
          : null,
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
        final lastText = 'ซิงก์ล่าสุด ${lastSyncText(state.lastSuccessAt)}';
        return Semantics(
          container: true,
          label: 'สถานะซิงก์',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                lastText,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall!.copyWith(color: context.tokens.ink2),
              ),
              if (syncing) ...[
                const SizedBox(height: 8),
                const SheetStatusMessage('กำลังซิงก์…'),
              ],
              if (failed) ...[
                const SizedBox(height: 8),
                const SheetStatusMessage(
                  'ซิงก์ไม่สำเร็จ · ลองอีกครั้ง',
                  isError: true,
                ),
              ],
              if (state.rejected > 0) ...[
                const SizedBox(height: 8),
                SheetStatusMessage(
                  'ซิงก์ไม่สำเร็จบางรายการ · ${state.rejected} รายการ',
                  isError: true,
                ),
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

/// ชื่อเจ้าของข้อมูลในประโยค บัญชีที่ไม่มีชื่อจะเป็นอีเมล ซึ่งอยู่บนหัวแผงแล้ว
String _ownerNameOf(AppAuthUser user) =>
    user.displayLabel == user.email ? 'บัญชีนี้' : ' ${user.displayLabel}';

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
              // อีเมลเต็มอยู่บนหัวแผงนี้แล้ว ใส่ในย่อหน้าซ้ำจะหักกลางคำตอนยาว
              'หากเชื่อม ข้อมูลทั้งหมดจะเป็นของ${_ownerNameOf(user)}',
              style: Theme.of(context).textTheme.bodySmall!.copyWith(
                color: context.tokens.ink2,
              ),
            )
          else
            Text(
              'ยังตรวจสอบข้อมูล Guest ไม่สำเร็จ '
              'ระหว่างนี้แอปใช้ข้อมูล Guest ต่อได้ตามปกติ ข้อมูลไม่หาย '
              'กดกลับแล้วค่อยมาลองใหม่ที่ตั้งค่าเมื่อไหร่ก็ได้',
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
          // ยังไม่รู้ว่ามีข้อมูลอะไร จึงยังตัดสินใจข้ามไม่ได้
          // ถ้าโชว์ปุ่มไว้จะกดแล้วไม่เกิดอะไร
          // เพราะ declineGuestData ต้องใช้ fingerprint ของผลตรวจ
          if (summary != null || isChecking) ...[
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: isClaiming || isChecking
                  ? null
                  : context.read<AuthCubit>().declineGuestData,
              child: const Text('ใช้บัญชีโดยไม่เชื่อมข้อมูล'),
            ),
          ],
          // ตรวจไม่สำเร็จบอกไปแล้วในย่อหน้าด้านบน ไม่ต้องพูดซ้ำ
          if (summary != null && state.message != null) ...[
            const SizedBox(height: 10),
            SheetStatusMessage(
              state.message!,
              isError: state.status == AuthActionStatus.error,
            ),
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
            // WORD JOINER กันคำหักกลางคำตอนตัวอักษรใหญ่
            'การเข้าสู่ระบบเป็นตัว\u2060เลือก และจะไม่ส่งข้อมูล '
            'Project, Task, Event หรือ Subscription '
            'ออกจากเครื่องในขั้น\u2060ตอนนี้',
            style: Theme.of(
              context,
            ).textTheme.bodySmall!.copyWith(color: t.ink2),
          ),
        ],
      ),
    );
  }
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

  /// รูปกว้าง 52 บวกระยะห่างจากข้อความ
  static const _avatarRoom = 65.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final emailStyle = text.bodySmall!.copyWith(color: context.tokens.ink2);
    final avatar = AccountAvatar(name: name, avatarUrl: avatarUrl);
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // บัญชีที่ไม่มีชื่อ ชื่อคืออีเมล ไม่ต้องแสดงซ้ำสองบรรทัด
        if (name != email)
          Text(
            name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.titleMedium,
          ),
        if (email.isNotEmpty) ...[
          const SizedBox(height: 2),
          _AccountEmail(email: email, style: emailStyle),
        ],
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final room = constraints.maxWidth - _avatarRoom;
        if (singleLineWidth(context, email, emailStyle) <= room) {
          return Row(
            children: [
              avatar,
              const SizedBox(width: 13),
              Expanded(child: details),
            ],
          );
        }
        // ไม่พอวางข้างรูป ให้รูปขึ้นไปบรรทัดบน อีเมลจะได้ความกว้างเต็มแผง
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [avatar, const SizedBox(height: 10), details],
        );
      },
    );
  }
}

/// อีเมลบรรทัดเดียว เลือกคัดลอกได้ ยาวกว่าที่ว่างก็เลื่อนแนวนอนดูได้
///
/// อีเมลไม่มีจุดตัดคำที่อ่านรู้เรื่อง ถ้าปล่อยตัดบรรทัดเองจะหักกลางคำ
/// และห้ามใส่อักขระช่วยตัดคำ เพราะจะติดไปตอนคัดลอก
class _AccountEmail extends StatefulWidget {
  const _AccountEmail({required this.email, required this.style});

  final String email;
  final TextStyle style;

  @override
  State<_AccountEmail> createState() => _AccountEmailState();
}

class _AccountEmailState extends State<_AccountEmail> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final overflows =
            singleLineWidth(context, widget.email, widget.style) >
            constraints.maxWidth;
        // SelectableText ชิงการลากแนวนอนไปเลือกข้อความ เลื่อนดูอีเมลยาวไม่ได้
        // SelectionArea เลือกด้วยการกดค้าง การลากจึงเป็นของตัวเลื่อน
        return SelectionArea(
          child: Scrollbar(
            controller: _scroll,
            // ไม่มีแถบเลื่อน อีเมลที่ถูกตัดตรงขอบจะดูเหมือนสั้นกว่าความจริง
            thumbVisibility: overflows,
            child: SingleChildScrollView(
              controller: _scroll,
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.only(bottom: overflows ? 10 : 0),
              child: Text(
                widget.email,
                softWrap: false,
                semanticsLabel: 'อีเมลบัญชี ${widget.email}',
                style: widget.style,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// รูปบัญชี ใช้ตัวแรกของชื่อแทนเมื่อไม่มีรูปหรือโหลดไม่ได้
class AccountAvatar extends StatelessWidget {
  const AccountAvatar({
    required this.name,
    required this.avatarUrl,
    this.solid = false,
    super.key,
  });

  final String name;
  final String? avatarUrl;

  /// ตัวอักษรแรกบนพื้นทึบสี Space แบบการ์ดบัญชีของหน้าตั้งค่า
  /// ไม่ส่ง = พื้นอ่อนแบบแผงบัญชี
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final url = avatarUrl;
    final letter = name.trim().isEmpty ? 'บ' : name.trim().characters.first;
    final fallback = CircleAvatar(
      radius: 26,
      backgroundColor: solid ? spaceAccent.hex : t.surfaceOf(spaceAccent),
      foregroundColor: solid ? t.inkOnAccent : t.inkOf(spaceAccent),
      child: Text(
        letter,
        style: solid
            ? Theme.of(
                context,
              ).textTheme.headlineSmall!.copyWith(color: t.inkOnAccent)
            : null,
      ),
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
