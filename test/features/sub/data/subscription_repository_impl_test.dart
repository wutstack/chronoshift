import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/sub/data/repositories/subscription_repository_impl.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ActiveOwner owner;
  late SubscriptionRepositoryImpl repository;

  setUp(() {
    // ฐานข้อมูลจริงในหน่วยความจำ — ได้ทดสอบ SQL จริงโดยไม่ต้อง mock DAO
    db = AppDatabase(NativeDatabase.memory());
    owner = ActiveOwner();
    repository = SubscriptionRepositoryImpl(db, activeOwner: owner);
  });

  tearDown(() async {
    await owner.close();
    await db.close();
  });

  Future<Subscription> create({
    String name = 'สตรีมมิ่งหนัง',
    SubCategory category = SubCategory.entertain,
    BillingCycle billingCycle = BillingCycle.monthly,
    double price = 419,
    DateTime? nextBillingDate,
    SubscriptionStatus status = SubscriptionStatus.active,
    String? icon,
  }) => repository.create(
    name: name,
    category: category,
    billingCycle: billingCycle,
    price: price,
    nextBillingDate: nextBillingDate ?? DateTime(2026, 9),
    status: status,
    icon: icon,
  );

  group('create', () {
    test('ได้ id กับเวลาที่ตั้งให้ และอ่านกลับมาได้', () async {
      final created = await create();

      expect(created.id, isNotEmpty);
      expect(created.createdAt.isUtc, isTrue);
      expect(created.updatedAt, created.createdAt);
      expect(created.currency, 'THB', reason: 'v1 เก็บบาทเสมอ');
      expect(
        created.autoRenew,
        isTrue,
        reason: 'ค่าตั้งต้นคือต่ออายุอัตโนมัติ',
      );
      expect(created.status, SubscriptionStatus.active);

      expect(await repository.watchAll().first, [created]);
    });

    test('ไม่ระบุไอคอน ได้ null (ใช้ตัวอักษรตัวแรกของชื่อ)', () async {
      final created = await create();

      expect(created.icon, isNull);
      expect((await repository.watchAll().first).single.icon, isNull);
    });

    test('เก็บ key ของ Service icon แล้วอ่านกลับมาได้', () async {
      final created = await create(name: 'Netflix', icon: 'netflix');

      expect(created.icon, 'netflix');
      expect((await repository.watchAll().first).single.icon, 'netflix');
    });

    test('key ที่แอปรุ่นนี้ไม่รู้จักก็เก็บและอ่านกลับได้ตามเดิม', () async {
      await create(icon: 'service-from-a-newer-app');

      expect(
        (await repository.watchAll().first).single.icon,
        'service-from-a-newer-app',
      );
    });

    test('เก็บวันตัดเงินรอบถัดไปแล้วอ่านกลับมาได้วันเดิม', () async {
      await create(nextBillingDate: DateTime(2026, 10, 15));

      final subscription = (await repository.watchAll().first).single;
      expect(subscription.nextBillingDate, DateTime(2026, 10, 15));
    });

    test('เวลาที่ติดมากับวันตัดเงินถูกตัดออกก่อนเก็บ', () async {
      await create(nextBillingDate: DateTime(2026, 9, 1, 22, 15));

      final subscription = (await repository.watchAll().first).single;
      expect(subscription.nextBillingDate, DateTime(2026, 9));
    });

    test('เก็บหมวดหมู่ครบเจ็ดหมวดและรอบบิลครบสามแบบ', () async {
      for (final category in SubCategory.values) {
        await create(name: category.name, category: category);
      }
      for (final cycle in BillingCycle.values) {
        await create(name: cycle.name, billingCycle: cycle);
      }

      final all = await repository.watchAll().first;
      expect(
        all.where((s) => s.name == SubCategory.entertain.name).single.category,
        SubCategory.entertain,
      );
      expect(
        all.where((s) => s.name == BillingCycle.daily.name).single.billingCycle,
        BillingCycle.daily,
      );
    });

    test('สร้างเป็นสถานะยกเลิกแล้วได้ตรง ๆ', () async {
      await create(status: SubscriptionStatus.cancelled);

      final subscription = (await repository.watchAll().first).single;
      expect(subscription.status, SubscriptionStatus.cancelled);
    });

    test('ราคาติดลบถูก CHECK ของตารางกันไว้', () async {
      // ชั้น domain กันอยู่แล้ว นี่คือด่านสุดท้ายเผื่อมีคนเรียก repo ตรง ๆ
      await expectLater(create(price: -1), throwsA(anything));
    });
  });

  group('watchAll', () {
    test('เรียงตามเวลาที่สร้าง', () async {
      final first = await create(name: 'หนึ่ง');
      final second = await create(name: 'สอง');

      final all = await repository.watchAll().first;
      expect(all.map((s) => s.id), [first.id, second.id]);
    });

    test('ปล่อยค่าใหม่เองทุกครั้งที่ข้อมูลเปลี่ยน', () async {
      final emissions = <int>[];
      final subscription = repository.watchAll().listen(
        (subscriptions) => emissions.add(subscriptions.length),
      );

      await pumpEventQueue();
      final created = await create();
      await pumpEventQueue();
      await repository.delete(created.id);
      await pumpEventQueue();

      await subscription.cancel();
      expect(emissions, [0, 1, 0]);
    });
  });

  group('update', () {
    test('เปลี่ยนค่าที่แก้ และเลื่อน updatedAt ให้ใหม่กว่าเดิม', () async {
      final created = await create();

      await repository.update(created.copyWith(name: 'ชื่อใหม่'));

      final updated = (await repository.watchAll().first).single;
      expect(updated.name, 'ชื่อใหม่');
      expect(updated.createdAt, created.createdAt);
      expect(
        updated.updatedAt.isBefore(created.updatedAt),
        isFalse,
        reason: 'updatedAt ต้องไม่ถอยหลัง',
      );
    });

    test('แก้ส่วนอื่นแล้วไอคอนเดิมยังอยู่', () async {
      final created = await create(name: 'Netflix', icon: 'netflix');

      await repository.update(created.copyWith(price: 499));

      final updated = (await repository.watchAll().first).single;
      expect(updated.price, 499);
      expect(updated.icon, 'netflix');
    });

    test('เปลี่ยนไอคอน และล้างกลับเป็นตัวอักษรได้', () async {
      final created = await create(name: 'Netflix', icon: 'netflix');

      await repository.update(created.copyWith(icon: 'disney_plus_hotstar'));
      expect(
        (await repository.watchAll().first).single.icon,
        'disney_plus_hotstar',
      );

      final changed = (await repository.watchAll().first).single;
      await repository.update(changed.copyWith(icon: null));
      expect((await repository.watchAll().first).single.icon, isNull);
    });

    test('บังคับ currency เป็น THB เสมอ ถึงจะส่งค่าอื่นเข้ามา', () async {
      final created = await create();

      await repository.update(created.copyWith(currency: 'USD'));

      final updated = (await repository.watchAll().first).single;
      expect(updated.currency, 'THB');
    });
  });

  group('delete', () {
    test('ลบแล้วหายจากรายการ', () async {
      final created = await create();

      await repository.delete(created.id);

      expect(await repository.watchAll().first, isEmpty);
    });

    test('ลบ id ที่ไม่มีอยู่ ไม่พังและไม่กระทบตัวอื่น', () async {
      await create();

      await repository.delete('ไม่มีอยู่จริง');

      expect(await repository.watchAll().first, hasLength(1));
    });
  });

  group('ช่องเตือนและวันตัดเงินล่าสุด (v9)', () {
    test('ไม่ระบุ ได้เตือนก่อน 1 วันและไม่รู้วันตัดเงินล่าสุด', () async {
      final created = await create();

      expect(created.reminderDays, 1);
      expect(created.lastBilledDate, isNull);
      final read = (await repository.watchAll().first).single;
      expect(read.reminderDays, 1);
      expect(read.lastBilledDate, isNull);
    });

    test('เก็บไม่เตือน (null) และวันที่ตัด (0) แล้วอ่านกลับได้', () async {
      await repository.create(
        name: 'ไม่เตือน',
        category: SubCategory.other,
        billingCycle: BillingCycle.monthly,
        price: 10,
        nextBillingDate: DateTime(2026, 9),
        reminderDays: null,
      );
      await repository.create(
        name: 'วันที่ตัด',
        category: SubCategory.other,
        billingCycle: BillingCycle.monthly,
        price: 10,
        nextBillingDate: DateTime(2026, 9),
        reminderDays: 0,
      );

      final read = await repository.watchAll().first;
      expect(read.map((s) => s.reminderDays), [null, 0]);
    });

    test('เก็บวันตัดเงินล่าสุดเป็นวันที่ ตัดเวลาที่ติดมาออก', () async {
      final created = await create();

      await repository.update(
        created.copyWith(lastBilledDate: DateTime(2026, 12, 5, 23, 59)),
      );

      final read = (await repository.watchAll().first).single;
      expect(read.lastBilledDate, DateTime(2026, 12, 5));
      final raw = await db
          .customSelect('SELECT last_billed_date FROM subscriptions')
          .getSingle();
      expect(raw.read<String>('last_billed_date'), '2026-12-05');
    });

    test('แก้ช่องอื่นแล้วค่าเตือนกับวันตัดเงินล่าสุดไม่หาย', () async {
      final created = await create();
      await repository.update(
        created.copyWith(
          reminderDays: 7,
          lastBilledDate: DateTime(2026, 12, 5),
        ),
      );

      final changed = (await repository.watchAll().first).single;
      await repository.update(changed.copyWith(price: 499));

      final read = (await repository.watchAll().first).single;
      expect(read.price, 499);
      expect(read.reminderDays, 7);
      expect(read.lastBilledDate, DateTime(2026, 12, 5));

      await repository.update(
        read.copyWith(reminderDays: null, lastBilledDate: null),
      );
      final cleared = (await repository.watchAll().first).single;
      expect(cleared.reminderDays, isNull);
      expect(cleared.lastBilledDate, isNull);
    });
  });
}
