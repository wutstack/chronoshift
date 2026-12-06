import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/database/owner_scope.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/sub/domain/billing_reminder_rules.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/repositories/subscription_repository.dart';
import 'package:chronoshifts/features/sync/domain/sync_write_notifier.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

/// v1 รองรับสกุลเงินเดียวคือบาท — ชั้นข้อมูลเป็นคนล็อกค่านี้ ไม่ใช่ผู้เรียก
const _currency = 'THB';

/// อ่าน/เขียนบริการที่สมัครไว้ผ่าน drift และแปลงแถวเป็น entity ของโดเมน
class SubscriptionRepositoryImpl implements SubscriptionRepository {
  SubscriptionRepositoryImpl(
    this._db, {
    required this._activeOwner,
    this.syncWrites,
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final ActiveOwner _activeOwner;
  final SyncWriteNotifier? syncWrites;
  final Uuid _uuid;

  @override
  Stream<List<Subscription>> watchAll() => _activeOwner.bind((userId) {
    final query = _db.select(_db.subscriptions)
      ..where((s) => ownedBy(s.userId, userId) & s.deletedAt.isNull())
      ..orderBy([(s) => OrderingTerm.asc(s.createdAt)]);
    return query.watch().map((rows) => rows.map(_toEntity).toList());
  });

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
    String? icon,
    int? reminderDays = defaultBillingReminderDays,
  }) async {
    final now = DateTime.now().toUtc();
    final subscription = Subscription(
      id: _uuid.v4(),
      name: name,
      category: category,
      billingCycle: billingCycle,
      price: price,
      nextBillingDate: dateOnly(nextBillingDate),
      payment: payment,
      account: account,
      autoRenew: autoRenew,
      note: note,
      status: status,
      icon: icon,
      reminderDays: reminderDays,
      createdAt: now,
      updatedAt: now,
    );

    final userId = _activeOwner.userId;
    // toCompanion(false) ส่ง null ไปตรง ๆ — แถวแบบ data class ถือ null เป็น
    // "ไม่ระบุ" แล้วใช้ค่าตั้งต้นของคอลัมน์ บริการที่ตั้งไม่เตือนจะกลายเป็น
    // เตือนก่อน 1 วัน
    await _db
        .into(_db.subscriptions)
        .insert(_toRow(subscription, userId: userId).toCompanion(false));
    syncWrites?.notify(userId);
    return subscription;
  }

  @override
  Future<void> update(Subscription subscription) async {
    final userId = _activeOwner.userId;
    final changed =
        await (_db.update(_db.subscriptions)..where(
              (s) =>
                  s.id.equals(subscription.id) &
                  ownedBy(s.userId, userId) &
                  s.deletedAt.isNull(),
            ))
            .write(
              _toRow(
                subscription.copyWith(
                  currency: _currency,
                  updatedAt: DateTime.now().toUtc(),
                ),
                userId: userId,
              ).toCompanion(false),
            );
    if (changed == 0) {
      throw StateError('Subscription does not belong to the active owner.');
    }
    syncWrites?.notify(userId);
  }

  @override
  Future<void> delete(String id) async {
    final userId = _activeOwner.userId;
    final now = DateTime.now().toUtc();
    final changed =
        await (_db.update(_db.subscriptions)..where(
              (s) =>
                  s.id.equals(id) &
                  ownedBy(s.userId, userId) &
                  s.deletedAt.isNull(),
            ))
            .write(
              SubscriptionsCompanion(
                deletedAt: Value(now),
                updatedAt: Value(now),
                syncPending: const Value(true),
              ),
            );
    if (changed > 0) syncWrites?.notify(userId);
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
    icon: row.icon,
    reminderDays: row.reminderDays,
    lastBilledDate: row.lastBilledDate,
    createdAt: row.createdAt.toUtc(),
    updatedAt: row.updatedAt.toUtc(),
  );

  SubscriptionRow _toRow(
    Subscription subscription, {
    required String? userId,
  }) => SubscriptionRow(
    id: subscription.id,
    userId: userId,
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
    icon: subscription.icon,
    reminderDays: subscription.reminderDays,
    lastBilledDate: switch (subscription.lastBilledDate) {
      final date? => dateOnly(date),
      null => null,
    },
    createdAt: subscription.createdAt,
    updatedAt: subscription.updatedAt,
    syncPending: true,
  );
}
