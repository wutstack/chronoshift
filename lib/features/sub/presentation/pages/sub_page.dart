import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/widgets/empty_state.dart';
import 'package:chronoshifts/features/sub/presentation/cubit/subscriptions_cubit.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_card.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_sheet_launcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Lens Sub — บริการที่สมัครไว้ (แถวบนของการ์ดเท่านั้น ticket 11/12 มาต่อยอด)
class SubPage extends StatelessWidget {
  const SubPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<SubscriptionsCubit>().state;

    if (state is! SubscriptionsLoaded) return const SizedBox.shrink();

    if (state.subscriptions.isEmpty) {
      return const EmptyState(
        icon: Icons.credit_card_outlined,
        title: 'ยังไม่มี Subscription',
        message: 'แตะปุ่ม + ด้านล่างเพื่อเพิ่มบริการที่คุณสมัครไว้',
        accent: subAccent,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 132),
      itemCount: state.subscriptions.length,
      itemBuilder: (context, index) {
        final subscription = state.subscriptions[index];
        return SubscriptionCard(
          subscription: subscription,
          onTap: () =>
              openSubscriptionSheet(context, subscription: subscription),
        );
      },
    );
  }
}
