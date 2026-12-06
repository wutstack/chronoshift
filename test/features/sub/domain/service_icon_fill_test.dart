import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/service_icon.dart';
import 'package:chronoshifts/features/sub/domain/service_icon_fill.dart';
import 'package:flutter_test/flutter_test.dart';

final _utc = DateTime.utc(2026, 12, 6);

Subscription _subscription({
  String name = 'สตรีมมิ่ง',
  SubCategory category = SubCategory.other,
  String? icon,
}) => Subscription(
  id: 's1',
  name: name,
  category: category,
  billingCycle: BillingCycle.monthly,
  price: 100,
  nextBillingDate: DateTime(2026, 12, 20),
  createdAt: _utc,
  updatedAt: _utc,
  icon: icon,
);

void main() {
  group('บริการใหม่', () {
    test('เริ่มเป็นตัวอักษร หมวดบันเทิง และยังไม่ได้ใส่อะไรให้', () {
      final fill = ServiceIconFill.create();

      expect(fill.icon, isNull);
      expect(fill.category, SubCategory.entertain);
      expect(fill.filledFrom, isNull);
    });

    test('พิมพ์ชื่อที่ตรง catalog ได้ไอคอนและหมวดตั้งต้นของบริการนั้น', () {
      final fill = ServiceIconFill.create().renamed('spotify');

      expect(fill.icon, 'spotify');
      expect(fill.category, SubCategory.music);
      expect(fill.filledFrom?.key, 'spotify');
      expect(fill.filledIcon, isTrue);
      expect(fill.filledCategory, isTrue);
    });

    test('พิมพ์ยังไม่ครบคำ ยังไม่ใส่ให้', () {
      final fill = ServiceIconFill.create().renamed('Spot');

      expect(fill.icon, isNull);
      expect(fill.category, SubCategory.entertain);
      expect(fill.filledFrom, isNull);
    });

    test('แก้ชื่อจนไม่ตรงแล้ว ไอคอนและหมวดกลับเป็นค่าก่อนใส่ให้', () {
      final fill = ServiceIconFill.create()
          .renamed('Spotify')
          .renamed('Spotify ครอบครัว');

      expect(fill.icon, isNull);
      expect(fill.category, SubCategory.entertain);
      expect(fill.filledFrom, isNull);
    });

    test('แก้ชื่อเป็นอีกบริการ ไอคอนและหมวดเดินตามชื่อใหม่', () {
      final fill = ServiceIconFill.create()
          .renamed('Spotify')
          .renamed('iCloud+');

      expect(fill.icon, 'icloud_plus');
      expect(fill.category, SubCategory.cloud);
    });

    test('เลือกไอคอนเองแล้วพิมพ์ชื่อต่อ ไอคอนไม่เปลี่ยน แต่หมวดยังใส่ให้', () {
      final fill = ServiceIconFill.create()
          .pickIcon('netflix')
          .renamed('Spotify');

      expect(fill.icon, 'netflix');
      expect(fill.category, SubCategory.music);
      expect(fill.filledIcon, isFalse);
      expect(fill.filledCategory, isTrue);
      expect(fill.filledFrom?.key, 'spotify');
    });

    test('เลือกตัวอักษรเองก็นับว่าเลือกแล้ว พิมพ์ชื่อที่รู้จักไม่ได้ไอคอน', () {
      final fill = ServiceIconFill.create().pickIcon(null).renamed('Netflix');

      expect(fill.icon, isNull);
      expect(fill.filledIcon, isFalse);
    });

    test('เลือกหมวดเองแล้วพิมพ์ชื่อ หมวดไม่เปลี่ยน แต่ไอคอนยังใส่ให้', () {
      final fill = ServiceIconFill.create()
          .pickCategory(SubCategory.work)
          .renamed('Netflix');

      expect(fill.icon, 'netflix');
      expect(fill.category, SubCategory.work);
      expect(fill.filledIcon, isTrue);
      expect(fill.filledCategory, isFalse);
    });

    test('เลือกเองทั้งสองช่องแล้ว ชื่อที่ตรงไม่ใส่อะไรให้', () {
      final fill = ServiceIconFill.create()
          .pickIcon('max')
          .pickCategory(SubCategory.other)
          .renamed('Netflix');

      expect(fill.icon, 'max');
      expect(fill.category, SubCategory.other);
      expect(fill.filledFrom, isNull);
    });

    test('เลือกหมวดหลังแอปใส่ให้ ชื่อเปลี่ยนต่อหมวดก็ไม่เปลี่ยนแล้ว', () {
      final fill = ServiceIconFill.create()
          .renamed('Netflix')
          .pickCategory(SubCategory.learn)
          .renamed('Duolingo');

      expect(fill.category, SubCategory.learn);
      expect(fill.icon, 'duolingo');
    });
  });

  group('แก้บริการเดิม', () {
    test('เปิดฟอร์มแล้วไม่ใส่อะไรให้ ถึงชื่อเดิมจะตรง catalog', () {
      final fill = ServiceIconFill.edit(_subscription(name: 'Netflix'));

      expect(fill.icon, isNull);
      expect(fill.category, SubCategory.other);
      expect(fill.filledFrom, isNull);
    });

    test('ไม่มีไอคอน แก้ชื่อแล้วได้ไอคอน แต่หมวดที่บันทึกไว้ไม่ถูกทับ', () {
      final fill = ServiceIconFill.edit(
        _subscription(name: 'Netflx'),
      ).renamed('Netflix');

      expect(fill.icon, 'netflix');
      expect(fill.category, SubCategory.other);
      expect(fill.filledIcon, isTrue);
      expect(fill.filledCategory, isFalse);
    });

    test('มีไอคอนอยู่แล้ว แก้ชื่อเป็นบริการอื่นไอคอนเดิมยังอยู่', () {
      final fill = ServiceIconFill.edit(
        _subscription(name: 'Netflix', icon: 'netflix'),
      ).renamed('Spotify');

      expect(fill.icon, 'netflix');
      expect(fill.filledFrom, isNull);
    });

    test('key ที่แอปรุ่นนี้ไม่รู้จักไม่หายเพราะแก้ชื่อ', () {
      final fill = ServiceIconFill.edit(
        _subscription(icon: 'brand_new_service'),
      ).renamed('Netflix');

      expect(serviceIconOf(fill.icon), isNull);
      expect(fill.icon, 'brand_new_service');
    });

    test('เลือกหมวดใหม่เองได้ตามปกติ', () {
      final fill = ServiceIconFill.edit(
        _subscription(),
      ).pickCategory(SubCategory.music);

      expect(fill.category, SubCategory.music);
    });
  });
}
