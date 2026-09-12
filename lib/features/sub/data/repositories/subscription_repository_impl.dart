import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/repositories/subscription_repository.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

/// v1 รองรับสกุลเงินเดียวคือบาท — ชั้นข้อมูลเป็นคนล็อกค่านี้ ไม่ใช่ผู้เรียก
/// (ดูเหตุผลใน `docs/spec-v1.md`)
const _currency = 'THB';

/// อ่าน/เขียนบริการที่สมัครไว้ผ่าน drift และแปลงแถวเป็น entity ของโดเมน
class SubscriptionRepositoryImpl implements SubscriptionRepository {
  SubscriptionRepositoryImpl(this._db, {Uuid? uuid})
    : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  @override
  Stream<List<Subscription>> watchAll() {
    final query = _db.select(_db.subscriptions)
      ..orderBy([(s) => OrderingTerm.asc(s.createdAt)]);
    return query.watch().map((rows) => rows.map(_toEntity).toList());
  }

  @override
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
  }) async {
    final now = DateTime.now().toUtc();
    final subscription = Subscription(
      id: _uuid.v4(),
      name: name,
      category: category,
      billingCycle: billingCycle,
      price: price,
      // ไม่ส่ง currency ที่นี่ — default ของ entity ตั้ง THB ให้เอง และ
      // create() ก็ไม่เปิดพารามิเตอร์ให้ผู้เรียกเปลี่ยนอยู่แล้ว
      nextBillingDate: dateOnly(nextBillingDate),
      payment: payment,
      account: account,
      autoRenew: autoRenew,
      note: note,
      status: status,
      createdAt: now,
      updatedAt: now,
    );

    await _db.into(_db.subscriptions).insert(_toRow(subscription));
    return subscription;
  }

  @override
  Future<void> update(Subscription subscription) async {
    await _db
        .update(_db.subscriptions)
        .replace(
          _toRow(
            subscription.copyWith(
              currency: _currency,
              updatedAt: DateTime.now().toUtc(),
            ),
          ),
        );
  }

  @override
  Future<void> delete(String id) async {
    await (_db.delete(_db.subscriptions)..where((s) => s.id.equals(id))).go();
  }

  Subscription _toEntity(SubscriptionRow row) => Subscription(
    id: row.id,
    name: row.name,
    category: row.category,
    billingCycle: row.billingCycle,
    price: row.price,
    currency: row.currency,
    nextBillingDate: row.nextBillingDate,
    payment: row.payment,
    account: row.account,
    autoRenew: row.autoRenew,
    note: row.note,
    status: row.status,
    createdAt: row.createdAt.toUtc(),
    updatedAt: row.updatedAt.toUtc(),
  );

  SubscriptionRow _toRow(Subscription subscription) => SubscriptionRow(
    id: subscription.id,
    name: subscription.name,
    category: subscription.category,
    billingCycle: subscription.billingCycle,
    price: subscription.price,
    currency: subscription.currency,
    nextBillingDate: subscription.nextBillingDate,
    payment: subscription.payment,
    account: subscription.account,
    autoRenew: subscription.autoRenew,
    note: subscription.note,
    status: subscription.status,
    createdAt: subscription.createdAt,
    updatedAt: subscription.updatedAt,
  );
}
