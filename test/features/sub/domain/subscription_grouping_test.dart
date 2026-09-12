import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/subscription_grouping.dart';
import 'package:flutter_test/flutter_test.dart';

final _today = DateTime(2026, 9, 12);
final _createdAt = DateTime.utc(2026, 8, 23);

Subscription _subscription({
  required String id,
  DateTime? nextBillingDate,
  SubscriptionStatus status = SubscriptionStatus.active,
}) => Subscription(
  id: id,
  name: 'บริการ $id',
  category: SubCategory.other,
  billingCycle: BillingCycle.monthly,
  price: 100,
  nextBillingDate: nextBillingDate ?? _today,
  createdAt: _createdAt,
  updatedAt: _createdAt,
  status: status,
);

void main() {
  group('groupSubscriptions', () {
    test('แยกกำลังใช้งานกับยกเลิกแล้วออกจากกัน', () {
      final active = _subscription(id: 'a');
      final cancelled = _subscription(
        id: 'b',
        status: SubscriptionStatus.cancelled,
      );

      final groups = groupSubscriptions([active, cancelled], today: _today);

      expect(groups.active, [active]);
      expect(groups.cancelled, [cancelled]);
    });

    test('กำลังใช้งานเรียงตามจำนวนวันที่เหลือน้อยไปมาก', () {
      final far = _subscription(
        id: 'far',
        nextBillingDate: _today.add(const Duration(days: 20)),
      );
      final soon = _subscription(
        id: 'soon',
        nextBillingDate: _today.add(const Duration(days: 2)),
      );
      final overdue = _subscription(
        id: 'overdue',
        nextBillingDate: _today.subtract(const Duration(days: 5)),
      );

      final groups = groupSubscriptions([far, soon, overdue], today: _today);

      expect(
        groups.active.map((s) => s.id),
        ['overdue', 'soon', 'far'],
        reason: 'ที่เลยกำหนดต้องอยู่บนสุดเพราะจำนวนวันติดลบน้อยที่สุด',
      );
    });

    test('ไม่มีบริการเลยได้กลุ่มว่างทั้งคู่', () {
      final groups = groupSubscriptions([], today: _today);

      expect(groups.active, isEmpty);
      expect(groups.cancelled, isEmpty);
    });
  });
}
