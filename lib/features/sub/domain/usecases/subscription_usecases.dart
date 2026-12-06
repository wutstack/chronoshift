import 'package:chronoshifts/features/sub/domain/billing_reminder_rules.dart';
import 'package:chronoshifts/features/sub/domain/billing_schedule.dart';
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
    int? reminderDays = defaultBillingReminderDays,
  }) {
    assertValidPrice(price);
    assertValidReminderDays(reminderDays);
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
      reminderDays: reminderDays,
    );
  }
}

/// บันทึกการแก้ไขบริการ
///
/// รับ `previous` คือบริการก่อนแก้ และ `today` เพื่อจำวันตัดเงินล่าสุดเมื่อ
/// การแก้ทำให้ชุดรอบบิลเปลี่ยน (`lastBilledDateAfterEdit`) ทุกทางที่บันทึก
/// บริการผ่านที่นี่ ยอดของเดือนจึงไม่ทิ้งรอบที่ตัดไปแล้ว
class UpdateSubscription {
  const UpdateSubscription(this._repository);

  final SubscriptionRepository _repository;

  Future<void> call(
    Subscription subscription, {
    required Subscription previous,
    required DateTime today,
  }) {
    assertValidPrice(subscription.price);
    assertValidReminderDays(subscription.reminderDays);
    return _repository.update(
      subscription.copyWith(
        name: subscription.name.trim(),
        payment: subscription.payment.trim(),
        account: subscription.account.trim(),
        note: subscription.note.trim(),
        lastBilledDate: lastBilledDateAfterEdit(
          before: previous,
          after: subscription,
          today: today,
        ),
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
