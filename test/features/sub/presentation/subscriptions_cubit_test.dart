// mocktail เทียบ named argument ทุกตัวที่ signature มี การเขียนค่าเริ่มต้น
// ออกมาตรง ๆ จึงเป็น "ข้อความที่ยืนยัน" ไม่ใช่ของเกิน
// ignore_for_file: avoid_redundant_argument_values

import 'package:bloc_test/bloc_test.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/repositories/subscription_repository.dart';
import 'package:chronoshifts/features/sub/domain/usecases/subscription_usecases.dart';
import 'package:chronoshifts/features/sub/presentation/cubit/subscriptions_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockSubscriptionRepository extends Mock
    implements SubscriptionRepository {}

Subscription _subscription({String id = 's1', String name = 'สตรีมมิ่งหนัง'}) {
  final now = DateTime.utc(2026, 8, 23);
  return Subscription(
    id: id,
    name: name,
    category: SubCategory.entertain,
    billingCycle: BillingCycle.monthly,
    price: 419,
    nextBillingDate: DateTime(2026, 9, 1),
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

  SubscriptionsCubit buildCubit() => SubscriptionsCubit(
    watchSubscriptions: WatchSubscriptions(repository),
    createSubscription: CreateSubscription(repository),
    updateSubscription: UpdateSubscription(repository),
    deleteSubscription: DeleteSubscription(repository),
  );

  group('SubscriptionsCubit', () {
    test('เริ่มที่สถานะกำลังโหลด', () {
      when(repository.watchAll).thenAnswer((_) => const Stream.empty());
      expect(buildCubit().state, const SubscriptionsState.loading());
    });

    blocTest<SubscriptionsCubit, SubscriptionsState>(
      'ปล่อยรายการใหม่ทุกครั้งที่ stream ของ repository เปลี่ยน',
      setUp: () {
        when(repository.watchAll).thenAnswer(
          (_) => Stream.fromIterable([
            <Subscription>[],
            [_subscription()],
          ]),
        );
      },
      build: buildCubit,
      act: (cubit) => cubit.start(),
      expect: () => [
        const SubscriptionsState.loaded([]),
        SubscriptionsState.loaded([_subscription()]),
      ],
    );

    blocTest<SubscriptionsCubit, SubscriptionsState>(
      'เรียก start ซ้ำ ไม่ subscribe ซ้ำ',
      setUp: () {
        when(
          repository.watchAll,
        ).thenAnswer((_) => Stream.value([_subscription()]));
      },
      build: buildCubit,
      act: (cubit) => cubit
        ..start()
        ..start(),
      expect: () => [
        SubscriptionsState.loaded([_subscription()]),
      ],
    );

    test('create ส่งต่อให้ use case', () async {
      when(repository.watchAll).thenAnswer((_) => const Stream.empty());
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
          reminderDays: any(named: 'reminderDays'),
        ),
      ).thenAnswer((_) async => _subscription());

      await buildCubit().create(
        name: 'ใหม่',
        category: SubCategory.work,
        billingCycle: BillingCycle.yearly,
        price: 999,
        nextBillingDate: DateTime(2026, 12, 1),
      );

      verify(
        () => repository.create(
          name: 'ใหม่',
          category: SubCategory.work,
          billingCycle: BillingCycle.yearly,
          price: 999,
          nextBillingDate: DateTime(2026, 12, 1),
          payment: '',
          account: '',
          autoRenew: true,
          note: '',
          status: SubscriptionStatus.active,
          reminderDays: 1,
        ),
      ).called(1);
    });

    test('create ส่งไอคอนที่เลือกต่อให้ use case', () async {
      when(repository.watchAll).thenAnswer((_) => const Stream.empty());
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
          icon: any(named: 'icon'),
          reminderDays: any(named: 'reminderDays'),
        ),
      ).thenAnswer((_) async => _subscription());

      await buildCubit().create(
        name: 'Netflix',
        category: SubCategory.entertain,
        billingCycle: BillingCycle.monthly,
        price: 419,
        nextBillingDate: DateTime(2026, 12, 1),
        icon: 'netflix',
      );

      verify(
        () => repository.create(
          name: 'Netflix',
          category: SubCategory.entertain,
          billingCycle: BillingCycle.monthly,
          price: 419,
          nextBillingDate: DateTime(2026, 12, 1),
          payment: '',
          account: '',
          autoRenew: true,
          note: '',
          status: SubscriptionStatus.active,
          icon: 'netflix',
          reminderDays: 1,
        ),
      ).called(1);
    });

    test('update และ delete ส่งต่อให้ use case', () async {
      when(repository.watchAll).thenAnswer((_) => const Stream.empty());
      when(() => repository.update(any())).thenAnswer((_) async {});
      when(() => repository.delete(any())).thenAnswer((_) async {});

      final cubit = buildCubit();
      await cubit.update(
        _subscription(name: 'แก้แล้ว'),
        previous: _subscription(),
      );
      await cubit.delete('s1');

      verify(() => repository.update(any())).called(1);
      verify(() => repository.delete('s1')).called(1);
    });

    test('update ใช้วันนี้ของตอนบันทึก จำรอบที่ตัดแล้วเมื่อปิด', () async {
      when(repository.watchAll).thenAnswer((_) => const Stream.empty());
      when(() => repository.update(any())).thenAnswer((_) async {});
      var today = DateTime(2026, 12, 4);
      final cubit = SubscriptionsCubit(
        watchSubscriptions: WatchSubscriptions(repository),
        createSubscription: CreateSubscription(repository),
        updateSubscription: UpdateSubscription(repository),
        deleteSubscription: DeleteSubscription(repository),
        today: () => today,
      );
      addTearDown(cubit.close);
      final spotify = _subscription().copyWith(
        nextBillingDate: DateTime(2026, 12, 5),
      );

      today = DateTime(2026, 12, 9);
      await cubit.update(
        spotify.copyWith(
          autoRenew: false,
          nextBillingDate: DateTime(2027, 1, 5),
        ),
        previous: spotify,
      );

      final saved =
          verify(() => repository.update(captureAny())).captured.single
              as Subscription;
      expect(saved.lastBilledDate, DateTime(2026, 12, 5));
    });
  });
}
