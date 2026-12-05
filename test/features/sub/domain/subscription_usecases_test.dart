// mocktail เทียบ named argument ทุกตัวที่ signature มี การเขียนค่าเริ่มต้น
// ออกมาตรง ๆ จึงเป็น "ข้อความที่ยืนยัน" ไม่ใช่ของเกิน
// ignore_for_file: avoid_redundant_argument_values

import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/repositories/subscription_repository.dart';
import 'package:chronoshifts/features/sub/domain/subscription_price.dart';
import 'package:chronoshifts/features/sub/domain/usecases/subscription_usecases.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockSubscriptionRepository extends Mock
    implements SubscriptionRepository {}

Subscription _subscription({
  String id = 's1',
  String name = 'สตรีมมิ่งหนัง',
  double price = 419,
  String payment = '',
  String account = '',
  String note = '',
}) {
  final now = DateTime.utc(2026, 8, 23);
  return Subscription(
    id: id,
    name: name,
    category: SubCategory.entertain,
    billingCycle: BillingCycle.monthly,
    price: price,
    nextBillingDate: DateTime(2026, 9, 1),
    payment: payment,
    account: account,
    note: note,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  late _MockSubscriptionRepository repository;

  setUpAll(() {
    registerFallbackValue(_subscription());
    registerFallbackValue(SubCategory.other);
    registerFallbackValue(BillingCycle.monthly);
    registerFallbackValue(SubscriptionStatus.active);
    registerFallbackValue(DateTime(2026));
  });

  setUp(() {
    repository = _MockSubscriptionRepository();
  });

  group('WatchSubscriptions', () {
    test('ส่งต่อ stream จาก repository', () {
      final subscriptions = [_subscription()];
      when(
        repository.watchAll,
      ).thenAnswer((_) => Stream.value(subscriptions));

      expect(WatchSubscriptions(repository)(), emits(subscriptions));
    });
  });

  group('CreateSubscription', () {
    setUp(() {
      when(
        () => repository.create(
          name: any(named: 'name'),
          category: any(named: 'category'),
          billingCycle: any(named: 'billingCycle'),
          price: any(named: 'price'),
          nextBillingDate: any(named: 'nextBillingDate'),
          payment: any(named: 'payment'),
          account: any(named: 'account'),
          autoRenew: any(named: 'autoRenew'),
          note: any(named: 'note'),
          status: any(named: 'status'),
        ),
      ).thenAnswer((_) async => _subscription());
    });

    test('ตัดช่องว่างหัวท้ายของทุกช่องข้อความก่อนบันทึก', () async {
      await CreateSubscription(repository)(
        name: '  สตรีมมิ่งหนัง  ',
        category: SubCategory.entertain,
        billingCycle: BillingCycle.monthly,
        price: 419,
        nextBillingDate: DateTime(2026, 9, 1),
        payment: '  บัตรเครดิต ••4242  ',
        account: '  me@email.com  ',
        note: '  แชร์กับน้อง  ',
      );

      verify(
        () => repository.create(
          name: 'สตรีมมิ่งหนัง',
          category: SubCategory.entertain,
          billingCycle: BillingCycle.monthly,
          price: 419,
          nextBillingDate: DateTime(2026, 9, 1),
          payment: 'บัตรเครดิต ••4242',
          account: 'me@email.com',
          autoRenew: true,
          note: 'แชร์กับน้อง',
          status: SubscriptionStatus.active,
        ),
      ).called(1);
    });

    test('ราคาติดลบ โยน exception และไม่แตะ repository', () {
      expect(
        () => CreateSubscription(repository)(
          name: 'สตรีมมิ่งหนัง',
          category: SubCategory.entertain,
          billingCycle: BillingCycle.monthly,
          price: -1,
          nextBillingDate: DateTime(2026, 9, 1),
        ),
        throwsA(isA<InvalidPriceException>()),
      );

      verifyNever(
        () => repository.create(
          name: any(named: 'name'),
          category: any(named: 'category'),
          billingCycle: any(named: 'billingCycle'),
          price: any(named: 'price'),
          nextBillingDate: any(named: 'nextBillingDate'),
        ),
      );
    });

    test('ราคาศูนย์บาทบันทึกได้ — ไม่ใช่ค่าต้องห้าม', () async {
      await CreateSubscription(repository)(
        name: 'บริการฟรี',
        category: SubCategory.other,
        billingCycle: BillingCycle.monthly,
        price: 0,
        nextBillingDate: DateTime(2026, 9, 1),
      );

      verify(
        () => repository.create(
          name: 'บริการฟรี',
          category: SubCategory.other,
          billingCycle: BillingCycle.monthly,
          price: 0,
          nextBillingDate: DateTime(2026, 9, 1),
          payment: '',
          account: '',
          autoRenew: true,
          note: '',
          status: SubscriptionStatus.active,
        ),
      ).called(1);
    });
  });

  group('UpdateSubscription', () {
    setUp(() {
      when(() => repository.update(any())).thenAnswer((_) async {});
    });

    test('ตัดช่องว่างหัวท้ายก่อนบันทึก', () async {
      await UpdateSubscription(repository)(
        _subscription(
          name: '  ชื่อใหม่  ',
          payment: '  พร้อมเพย์  ',
          account: '  081  ',
          note: '  หมายเหตุ  ',
        ),
      );

      final saved =
          verify(() => repository.update(captureAny())).captured.single
              as Subscription;
      expect(saved.name, 'ชื่อใหม่');
      expect(saved.payment, 'พร้อมเพย์');
      expect(saved.account, '081');
      expect(saved.note, 'หมายเหตุ');
    });

    test('ราคาติดลบ โยน exception และไม่แตะ repository', () {
      expect(
        () => UpdateSubscription(repository)(_subscription(price: -5)),
        throwsA(isA<InvalidPriceException>()),
      );

      verifyNever(() => repository.update(any()));
    });

    test('ข้อความของ exception บอกราคาที่ผิด', () {
      expect(
        const InvalidPriceException(-5).toString(),
        contains('-5'),
      );
    });
  });

  group('DeleteSubscription', () {
    test('ส่ง id ต่อให้ repository', () async {
      when(() => repository.delete(any())).thenAnswer((_) async {});

      await DeleteSubscription(repository)('s1');

      verify(() => repository.delete('s1')).called(1);
    });
  });

  group('ToggleSubscriptionAutoRenew', () {
    // วันตัดเงินที่บันทึกไว้ของ _subscription() คือ 1 ก.ย.
    final aug30 = DateTime(2026, 8, 30);
    final sep5 = DateTime(2026, 9, 5);

    Future<Subscription> toggle(
      Subscription subscription, {
      required DateTime today,
    }) async {
      when(() => repository.update(any())).thenAnswer((_) async {});
      await ToggleSubscriptionAutoRenew(repository)(subscription, today: today);
      return verify(() => repository.update(captureAny())).captured.single
          as Subscription;
    }

    test('พลิกค่า autoRenew จากเปิดเป็นปิด', () async {
      final saved = await toggle(_subscription(), today: aug30);

      expect(saved.autoRenew, isFalse);
      expect(saved.nextBillingDate, DateTime(2026, 9, 1));
    });

    test('ปิดหลังเลยวันตัดเงิน เก็บรอบที่ผู้ใช้เห็นอยู่', () async {
      final saved = await toggle(_subscription(), today: sep5);

      expect(saved.autoRenew, isFalse);
      expect(
        saved.nextBillingDate,
        DateTime(2026, 10, 1),
        reason: 'ไม่งั้นการ์ดเด้งกลับไปเป็น 1 ก.ย. ที่เลยกำหนด',
      );
    });

    test('ปิดรายวัน วันที่ยังเป็นวันเริ่มตัดเงินเดิม', () async {
      final daily = _subscription().copyWith(
        billingCycle: BillingCycle.daily,
      );

      final saved = await toggle(daily, today: sep5);

      expect(saved.nextBillingDate, DateTime(2026, 9, 1));
    });

    test('พลิกค่า autoRenew จากปิดเป็นเปิด ไม่แตะฟิลด์อื่น', () async {
      final subscription = _subscription().copyWith(autoRenew: false);

      final saved = await toggle(subscription, today: sep5);

      expect(saved.autoRenew, isTrue);
      expect(saved, subscription.copyWith(autoRenew: true));
    });
  });
}
