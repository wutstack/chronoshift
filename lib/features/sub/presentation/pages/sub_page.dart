import 'dart:async';

import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/empty_state.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/subscription_grouping.dart';
import 'package:chronoshifts/features/sub/domain/subscription_summary.dart';
import 'package:chronoshifts/features/sub/presentation/cubit/subscriptions_cubit.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_card.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_sheet_launcher.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_summary_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Lens Sub — บริการที่สมัครไว้ แยกเป็น "กำลังใช้งาน" กับ "ยกเลิกแล้ว"
class SubPage extends StatefulWidget {
  const SubPage({super.key, this.todayProvider});

  final DateTime Function()? todayProvider;

  @override
  State<SubPage> createState() => _SubPageState();
}

class _SubPageState extends State<SubPage> with WidgetsBindingObserver {
  /// บริการที่ยกเลิกแล้วไม่ใช่สิ่งที่ต้องดูทุกวัน ซ่อนได้เมื่อมันเริ่มยาว
  bool _cancelledCollapsed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // ยอดเดือนนี้ ชิปนับวัน และรายการถัดไปขึ้นกับ "วันนี้"
    // แอปถูกเปิดค้างข้ามคืนได้ กลับมา foreground แล้วต้องคำนวณใหม่ทันที
    if (state == AppLifecycleState.resumed && mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<SubscriptionsCubit>().state;

    if (state is! SubscriptionsLoaded) return const SizedBox.shrink();

    if (state.subscriptions.isEmpty) {
      return EmptyState(
        icon: Icons.credit_card_outlined,
        title: 'ยังไม่มี Subscription',
        message: 'แตะปุ่ม + ด้านล่างเพื่อเพิ่มบริการที่คุณสมัครไว้',
        accent: subAccent,
        action: EmptyStateAction(
          label: 'เพิ่มบริการแรก',
          onPressed: () => unawaited(openSubscriptionSheet(context)),
        ),
      );
    }

    final currentDate = widget.todayProvider?.call() ?? today();
    final groups = groupSubscriptions(state.subscriptions, today: currentDate);
    final summary = buildSubscriptionSummary(
      state.subscriptions,
      today: currentDate,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 132),
      children: [
        if (summary != null)
          SubscriptionSummaryCard(summary: summary, today: currentDate),
        if (groups.active.isNotEmpty)
          _Section(
            title: SubscriptionStatus.active.label,
            subscriptions: groups.active,
            today: currentDate,
          ),
        if (groups.cancelled.isNotEmpty)
          _Section(
            title: SubscriptionStatus.cancelled.label,
            subscriptions: groups.cancelled,
            today: currentDate,
            collapsed: _cancelledCollapsed,
            onToggleCollapsed: () => setState(
              () => _cancelledCollapsed = !_cancelledCollapsed,
            ),
          ),
      ],
    );
  }
}

/// กลุ่มหนึ่งกลุ่มในรายการ — หัวข้อพร้อมตัวนับจำนวนตามด้วยการ์ดของกลุ่มนั้น
class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.subscriptions,
    required this.today,
    this.collapsed = false,
    this.onToggleCollapsed,
  });

  final String title;
  final List<Subscription> subscriptions;
  final DateTime today;
  final bool collapsed;

  /// `null` = กลุ่มนี้ยุบไม่ได้
  final VoidCallback? onToggleCollapsed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(4, 2, 4, 11),
      child: Row(
        children: [
          // Flexible คู่กับ Spacer แบ่งแถวครึ่งหนึ่ง หัวข้อจะหักคำ
          Expanded(
            child: Row(
              children: [
                Flexible(child: Text(title, style: text.bodyLarge)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  constraints: const BoxConstraints(minWidth: 18),
                  decoration: BoxDecoration(
                    color: t.sunk,
                    borderRadius: BorderRadius.circular(radiusChip),
                  ),
                  child: Text(
                    '${subscriptions.length}',
                    textAlign: TextAlign.center,
                    style: text.labelSmall!.copyWith(
                      color: t.ink2,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (onToggleCollapsed != null)
            Icon(
              collapsed ? Icons.expand_more_rounded : Icons.expand_less_rounded,
              size: 20,
              color: t.ink2,
            ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (onToggleCollapsed == null)
            header
          else
            Semantics(
              button: true,
              label:
                  '${collapsed ? 'แสดง' : 'ซ่อน'}กลุ่ม$title '
                  '${subscriptions.length} รายการ',
              onTap: onToggleCollapsed,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  hapticSelect(context);
                  onToggleCollapsed!();
                },
                child: MinTapTarget(
                  alignment: Alignment.centerLeft,
                  child: header,
                ),
              ),
            ),
          if (!collapsed)
            for (final subscription in subscriptions)
              SubscriptionCard(
                subscription: subscription,
                today: today,
                onTap: () =>
                    openSubscriptionSheet(context, subscription: subscription),
                onToggleAutoRenew: () => context
                    .read<SubscriptionsCubit>()
                    .toggleAutoRenew(subscription, today: today),
              ),
        ],
      ),
    );
  }
}
