import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/subscription_grouping.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// ศุกร์ 4 ธ.ค. 2569 — วันเดียวกับ artboard "Sub"
final _today = DateTime(2026, 12, 4);
final _createdAt = DateTime.utc(2026, 8, 23);

Subscription _subscription({
  required String id,
  String? name,
  DateTime? nextBillingDate,
  BillingCycle cycle = BillingCycle.monthly,
  bool autoRenew = true,
  SubscriptionStatus status = SubscriptionStatus.active,
}) => Subscription(
  id: id,
  name: name ?? 'บริการ $id',
  category: SubCategory.other,
  billingCycle: cycle,
  price: 100,
  nextBillingDate: nextBillingDate ?? _today,
  createdAt: _createdAt,
  updatedAt: _createdAt,
  autoRenew: autoRenew,
  status: status,
);

/// กลุ่มวันเดียวที่มีวันตัดเงินห่างจาก [today] [days] วัน
ChargeDay _dayIn(int days, {DateTime? today}) {
  final from = today ?? _today;
  final date = DateTime(from.year, from.month, from.day + days);
  return groupSubscriptions([
    _subscription(id: 'x', nextBillingDate: date, autoRenew: false),
  ], today: from).upcoming.single;
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
  });

  group('groupSubscriptions', () {
    test('ยกเลิกแล้วแยกออกไป ไม่อยู่ในตัดเงินถัดไป และคงลำดับเดิม', () {
      final groups = groupSubscriptions([
        _subscription(id: 'c2', status: SubscriptionStatus.cancelled),
        _subscription(id: 'a'),
        _subscription(id: 'c1', status: SubscriptionStatus.cancelled),
      ], today: _today);

      expect([for (final s in groups.cancelled) s.id], ['c2', 'c1']);
      expect(
        [
          for (final day in groups.upcoming)
            for (final s in day.subscriptions) s.id,
        ],
        ['a'],
      );
    });

    test('บริการวันเดียวกันอยู่ใต้หัวเดียวกัน เรียงตามชื่อ', () {
      final tomorrow = DateTime(2026, 12, 5);
      final groups = groupSubscriptions([
        _subscription(id: '1', name: 'YouTube', nextBillingDate: tomorrow),
        _subscription(id: '2', name: 'Netflix', nextBillingDate: _today),
        _subscription(id: '3', name: 'Spotify', nextBillingDate: tomorrow),
      ], today: _today);

      expect(groups.upcoming, hasLength(2));
      expect(groups.upcoming.last.date, tomorrow);
      expect(
        [for (final s in groups.upcoming.last.subscriptions) s.name],
        ['Spotify', 'YouTube'],
      );
    });

    test('ชื่อซ้ำกันในวันเดียวกัน เรียงด้วย id ให้ลำดับคงที่', () {
      final groups = groupSubscriptions([
        _subscription(id: 'b', name: 'Netflix'),
        _subscription(id: 'a', name: 'Netflix'),
      ], today: _today);

      expect(
        [for (final s in groups.upcoming.single.subscriptions) s.id],
        ['a', 'b'],
      );
    });

    test('เรียงตามวัน ที่เลยกำหนดอยู่บนสุด', () {
      final groups = groupSubscriptions([
        _subscription(id: 'far', nextBillingDate: DateTime(2026, 12, 20)),
        _subscription(id: 'soon', nextBillingDate: DateTime(2026, 12, 7)),
        _subscription(
          id: 'overdue',
          nextBillingDate: DateTime(2026, 12),
          autoRenew: false,
        ),
      ], today: _today);

      expect(
        [for (final day in groups.upcoming) day.subscriptions.single.id],
        ['overdue', 'soon', 'far'],
      );
      expect([for (final day in groups.upcoming) day.days], [-3, 3, 16]);
    });

    test('ต่ออัตโนมัติที่เลยวันที่บันทึกไว้ อยู่ที่รอบที่เลื่อนแล้ว', () {
      final groups = groupSubscriptions([
        _subscription(id: 'rolled', nextBillingDate: DateTime(2026, 11, 20)),
      ], today: _today);

      expect(groups.upcoming.single.date, DateTime(2026, 12, 20));
      expect(groups.upcoming.single.kind, ChargeDayKind.later);
    });

    test('ปิดต่ออายุที่เลยวันที่บันทึกไว้ เป็นเลยกำหนด', () {
      final groups = groupSubscriptions([
        _subscription(
          id: 'off',
          nextBillingDate: DateTime(2026, 11, 20),
          autoRenew: false,
        ),
      ], today: _today);

      expect(groups.upcoming.single.date, DateTime(2026, 11, 20));
      expect(groups.upcoming.single.days, -14);
      expect(groups.upcoming.single.kind, ChargeDayKind.overdue);
    });

    test('รายวันที่ต่ออัตโนมัติอยู่ใต้วันนี้เสมอ เพราะตัดทุกวัน', () {
      final groups = groupSubscriptions([
        _subscription(
          id: 'daily',
          cycle: BillingCycle.daily,
          nextBillingDate: DateTime(2026, 10),
        ),
      ], today: _today);

      expect(groups.upcoming.single.kind, ChargeDayKind.today);
    });

    test('รายวันที่ยังไม่ถึงวันเริ่ม อยู่ที่วันเริ่มตัดเงิน', () {
      final groups = groupSubscriptions([
        _subscription(
          id: 'daily',
          cycle: BillingCycle.daily,
          nextBillingDate: DateTime(2026, 12, 9),
        ),
      ], today: _today);

      expect(groups.upcoming.single.days, 5);
    });

    test('รายปีข้ามปีอยู่ท้ายสุด', () {
      final groups = groupSubscriptions([
        _subscription(
          id: 'yearly',
          cycle: BillingCycle.yearly,
          nextBillingDate: DateTime(2026, 3, 15),
        ),
        _subscription(id: 'monthly', nextBillingDate: DateTime(2026, 12, 18)),
      ], today: _today);

      expect(groups.upcoming.last.date, DateTime(2027, 3, 15));
    });

    test('เวลาในวันที่บันทึกไว้ไม่ทำให้แยกเป็นคนละหัว', () {
      final groups = groupSubscriptions([
        _subscription(id: 'a', nextBillingDate: DateTime(2026, 12, 7, 23, 59)),
        _subscription(id: 'b', nextBillingDate: DateTime(2026, 12, 7)),
      ], today: DateTime(2026, 12, 4, 18));

      expect(groups.upcoming, hasLength(1));
      expect(groups.upcoming.single.days, 3);
    });

    test('รายการว่างได้กลุ่มว่าง', () {
      final groups = groupSubscriptions([], today: _today);

      expect(groups.upcoming, isEmpty);
      expect(groups.cancelled, isEmpty);
    });
  });

  group('ChargeDay.kind', () {
    test('แบ่งช่วงตามจำนวนวัน', () {
      expect(_dayIn(-1).kind, ChargeDayKind.overdue);
      expect(_dayIn(0).kind, ChargeDayKind.today);
      expect(_dayIn(1).kind, ChargeDayKind.tomorrow);
      expect(_dayIn(2).kind, ChargeDayKind.soon);
      expect(_dayIn(7).kind, ChargeDayKind.soon);
      expect(_dayIn(8).kind, ChargeDayKind.later);
    });
  });

  group('chargeDayLabel', () {
    String label(int days, {DateTime? today}) =>
        chargeDayLabel(_dayIn(days, today: today), today: today ?? _today);

    test('ทุกช่วงของปีเดียวกัน', () {
      expect(label(-3), 'เลยกำหนด 3 วัน');
      expect(label(-1), 'เลยกำหนด 1 วัน');
      expect(label(0), 'วันนี้ · ศ. 4 ธ.ค.');
      expect(label(1), 'พรุ่งนี้ · ส. 5 ธ.ค.');
      expect(label(2), 'อีก 2 วัน · อา. 6 ธ.ค.');
      expect(label(7), 'อีก 7 วัน · ศ. 11 ธ.ค.');
      expect(label(8), '12 ธ.ค.', reason: 'เกิน 7 วันบอกแค่วันที่');
    });

    test('ข้ามปีใส่ปี พ.ศ. ทุกช่วง', () {
      final dec31 = DateTime(2026, 12, 31);
      expect(label(1, today: dec31), 'พรุ่งนี้ · ศ. 1 ม.ค. 2570');
      expect(
        label(0, today: DateTime(2026, 12, 30)),
        'วันนี้ · พ. 30 ธ.ค.',
        reason: 'ปีเดียวกันไม่ใส่ปี',
      );
      expect(
        label(2, today: DateTime(2026, 12, 30)),
        'อีก 2 วัน · ศ. 1 ม.ค. 2570',
      );
      expect(label(101), '15 มี.ค. 2570');
    });

    test('วันนี้ของปีหน้าไม่ใส่ปี เพราะเทียบกับปีของวันนี้', () {
      expect(label(0, today: DateTime(2027)), 'วันนี้ · ศ. 1 ม.ค.');
    });
  });

  group('chargeDaySpokenLabel', () {
    test('อ่านชื่อวันและเดือนเต็มพร้อมปี แทนตัวย่อ', () {
      expect(
        chargeDaySpokenLabel(_dayIn(0)),
        'วันนี้ วันศุกร์ที่ 4 ธันวาคม 2569',
      );
      expect(
        chargeDaySpokenLabel(_dayIn(1)),
        'พรุ่งนี้ วันเสาร์ที่ 5 ธันวาคม 2569',
      );
      expect(
        chargeDaySpokenLabel(_dayIn(3)),
        'อีก 3 วัน วันจันทร์ที่ 7 ธันวาคม 2569',
      );
      expect(chargeDaySpokenLabel(_dayIn(101)), 'วันจันทร์ที่ 15 มีนาคม 2570');
    });

    test('เลยกำหนดบอกวันที่ด้วย ซึ่งบนจอไม่มี', () {
      expect(
        chargeDaySpokenLabel(_dayIn(-3)),
        'เลยกำหนด 3 วัน วันอังคารที่ 1 ธันวาคม 2569',
      );
    });
  });
}
