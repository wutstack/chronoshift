import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/repositories/subscription_repository.dart';
import 'package:chronoshifts/features/sub/domain/subscription_price.dart';

/// เฝ้าดูบริการทั้งหมด — ปล่อยค่าใหม่ทุกครั้งที่ข้อมูลเปลี่ยน
class WatchSubscriptions {
  const WatchSubscriptions(this._repository);

  final SubscriptionRepository _repository;

  Stream<List<Subscription>> call() => _repository.watchAll();
}

/// สร้างบริการใหม่
class CreateSubscription {
  const CreateSubscription(this._repository);

  final SubscriptionRepository _repository;

  Future<Subscription> call({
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
  }) {
    assertValidPrice(price);
    return _repository.create(
      name: name.trim(),
      category: category,
      billingCycle: billingCycle,
      price: price,
      nextBillingDate: nextBillingDate,
      payment: payment.trim(),
      account: account.trim(),
      autoRenew: autoRenew,
      note: note.trim(),
      status: status,
      icon: icon,
    );
  }
}

/// บันทึกการแก้ไขบริการ
class UpdateSubscription {
  const UpdateSubscription(this._repository);

  final SubscriptionRepository _repository;

  Future<void> call(Subscription subscription) {
    assertValidPrice(subscription.price);
    return _repository.update(
      subscription.copyWith(
        name: subscription.name.trim(),
        payment: subscription.payment.trim(),
        account: subscription.account.trim(),
        note: subscription.note.trim(),
      ),
    );
  }
}

/// ลบบริการทิ้ง
class DeleteSubscription {
  const DeleteSubscription(this._repository);

  final SubscriptionRepository _repository;

  Future<void> call(String id) => _repository.delete(id);
}
