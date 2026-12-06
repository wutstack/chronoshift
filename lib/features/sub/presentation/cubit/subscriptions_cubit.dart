import 'dart:async';

import 'package:chronoshifts/core/utils/thai_date_format.dart';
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
///
/// `today` ฉีดเข้ามาได้เพื่อเทสต์ — ใช้ตอนบันทึกการแก้ไขเท่านั้น อ่านใหม่
/// ทุกครั้ง ไม่เก็บค่าไว้
class SubscriptionsCubit extends Cubit<SubscriptionsState> {
  SubscriptionsCubit({
    required this.watchSubscriptions,
    required this.createSubscription,
    required this.updateSubscription,
    required this.deleteSubscription,
    DateTime Function()? today,
  }) : _today = today ?? _deviceToday,
       super(const SubscriptionsState.loading());

  final WatchSubscriptions watchSubscriptions;
  final CreateSubscription createSubscription;
  final UpdateSubscription updateSubscription;
  final DeleteSubscription deleteSubscription;
  final DateTime Function() _today;

  static DateTime _deviceToday() => today();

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
    String? icon,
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
    icon: icon,
  );

  /// บันทึก [subscription] ที่แก้มาจาก [previous] (ตัวที่เปิดฟอร์ม)
  Future<void> update(
    Subscription subscription, {
    required Subscription previous,
  }) => updateSubscription(subscription, previous: previous, today: _today());

  Future<void> delete(String id) => deleteSubscription(id);

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
