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

/// เปิด/ปิดต่ออายุอัตโนมัติ
///
/// แยกจาก [UpdateSubscription] เหมือน `ToggleTaskDone` ของ Space เพราะเป็น
/// การกดครั้งเดียวจากการ์ด ไม่ใช่การบันทึกฟอร์มทั้งใบ จุดเรียกจึงไม่ต้องรู้
/// ฟิลด์อื่นของบริการเลย แค่ส่งตัวที่กดมาให้พลิกค่าเดียว
///
/// ตอนปิด เก็บรอบถัดไปที่ผู้ใช้เห็นอยู่ ([nextBillingDateOf]) ลงไปด้วย เพราะ
/// ปิดแล้ววันที่ไม่เลื่อนเองอีก ถ้าเก็บวันตั้งต้นเดิมไว้ การ์ดจะเด้งกลับไปเป็น
/// รอบเก่าที่ "เลยกำหนด" ยกเว้นรายวันที่วันที่คือวันเริ่มตัดเงิน ไม่ใช่รอบ
class ToggleSubscriptionAutoRenew {
  const ToggleSubscriptionAutoRenew(this._repository);

  final SubscriptionRepository _repository;

  Future<void> call(Subscription subscription, {required DateTime today}) {
    final turningOff = subscription.autoRenew;
    final keepsStartDate = subscription.billingCycle == BillingCycle.daily;
    return _repository.update(
      subscription.copyWith(
        autoRenew: !subscription.autoRenew,
        nextBillingDate: turningOff && !keepsStartDate
            ? nextBillingDateOf(subscription, today: today)
            : subscription.nextBillingDate,
      ),
    );
  }
}
