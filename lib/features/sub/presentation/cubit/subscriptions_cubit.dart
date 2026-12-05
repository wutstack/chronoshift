import 'dart:async';

import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/usecases/subscription_usecases.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'subscriptions_cubit.freezed.dart';

@freezed
sealed class SubscriptionsState with _$SubscriptionsState {
  /// ยังอ่านจากฐานข้อมูลไม่เสร็จ — สั้นมากเพราะเป็นฐานข้อมูลในเครื่อง
  const factory SubscriptionsState.loading() = SubscriptionsLoading;

  const factory SubscriptionsState.loaded(List<Subscription> subscriptions) =
      SubscriptionsLoaded;
}

/// ถือรายการบริการให้ Lens Sub
///
/// subscribe กับ stream ของ repository ทำให้ทุกการเพิ่ม/แก้/ลบสะท้อนขึ้นจอเอง
/// โดยไม่ต้องสั่งโหลดใหม่หลังบันทึก เหมือน `ProjectsCubit`
class SubscriptionsCubit extends Cubit<SubscriptionsState> {
  SubscriptionsCubit({
    required this.watchSubscriptions,
    required this.createSubscription,
    required this.updateSubscription,
    required this.deleteSubscription,
    required this.toggleSubscriptionAutoRenew,
  }) : super(const SubscriptionsState.loading());

  final WatchSubscriptions watchSubscriptions;
  final CreateSubscription createSubscription;
  final UpdateSubscription updateSubscription;
  final DeleteSubscription deleteSubscription;
  final ToggleSubscriptionAutoRenew toggleSubscriptionAutoRenew;

  StreamSubscription<List<Subscription>>? _subscription;

  void start() {
    _subscription ??= watchSubscriptions().listen(
      (subscriptions) => emit(SubscriptionsState.loaded(subscriptions)),
    );
  }

  Future<Subscription> create({
    required String name,
    required SubCategory category,
    required BillingCycle billingCycle,
    required double price,
    required DateTime nextBillingDate,
    String payment = '',
    String account = '',
    bool autoRenew = true,
    String note = '',
    SubscriptionStatus status = SubscriptionStatus.active,
  }) => createSubscription(
    name: name,
    category: category,
    billingCycle: billingCycle,
    price: price,
    nextBillingDate: nextBillingDate,
    payment: payment,
    account: account,
    autoRenew: autoRenew,
    note: note,
    status: status,
  );

  Future<void> update(Subscription subscription) =>
      updateSubscription(subscription);

  Future<void> delete(String id) => deleteSubscription(id);

  /// [today] มาจากหน้าที่กด — หน้าเดียวกับที่คำนวณรอบถัดไปบนการ์ด
  Future<void> toggleAutoRenew(
    Subscription subscription, {
    required DateTime today,
  }) => toggleSubscriptionAutoRenew(subscription, today: today);

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
