import 'dart:async';

import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/presentation/cubit/subscriptions_cubit.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_form_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// เปิดฟอร์มบริการ แล้วต่อผลลัพธ์เข้ากับ cubit
Future<void> openSubscriptionSheet(
  BuildContext context, {
  Subscription? subscription,
}) {
  final subscriptions = context.read<SubscriptionsCubit>();

  void save(SubscriptionDraft draft) {
    if (subscription == null) {
      unawaited(
        subscriptions.create(
          name: draft.name,
          category: draft.category,
          billingCycle: draft.billingCycle,
          price: draft.price,
          nextBillingDate: draft.nextBillingDate,
          payment: draft.payment,
          account: draft.account,
          autoRenew: draft.autoRenew,
          note: draft.note,
          status: draft.status,
          icon: draft.icon,
        ),
      );
      return;
    }

    unawaited(
      subscriptions.update(
        subscription.copyWith(
          name: draft.name,
          category: draft.category,
          billingCycle: draft.billingCycle,
          price: draft.price,
          nextBillingDate: draft.nextBillingDate,
          payment: draft.payment,
          account: draft.account,
          autoRenew: draft.autoRenew,
          note: draft.note,
          status: draft.status,
          icon: draft.icon,
        ),
        previous: subscription,
      ),
    );
  }

  return showAppSheet<void>(
    context: context,
    builder: (sheetContext) => SubscriptionFormSheet(
      subscription: subscription,
      onSave: (draft) {
        Navigator.of(sheetContext).pop();
        save(draft);
      },
      onCancel: () => Navigator.of(sheetContext).pop(),
      onDelete: subscription == null
          ? null
          : () {
              Navigator.of(sheetContext).pop();
              unawaited(subscriptions.delete(subscription.id));
            },
    ),
  );
}
