import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/service_icon.dart';

/// ไอคอนกับหมวดหมู่ในฟอร์มบริการ และกติกาที่ฟอร์มใส่สองช่องนี้ให้เองจากชื่อ
///
/// พิมพ์ชื่อที่ตรง catalog แล้วได้ไอคอนกับหมวดตั้งต้นของบริการนั้น ช่องที่
/// ผู้ใช้เลือกเองแล้วไม่ถูกทับอีก (เลือกไอคอนเองแล้วพิมพ์ชื่อต่อ ไอคอนไม่
/// เปลี่ยน)
/// ค่าที่แอปใส่ให้ตามชื่อเดินตามชื่อเสมอ แก้ชื่อจนไม่ตรงแล้ว ช่องนั้นกลับเป็น
/// ค่าก่อนแอปใส่ให้ (pop-bento ticket 11)
final class ServiceIconFill {
  const ServiceIconFill._(
    this.icon,
    this.category,
    this._baseCategory,
    this._iconChosen,
    this._categoryChosen, [
    this._match,
  ]);

  /// บริการใหม่: ยังไม่มีอะไรที่ผู้ใช้เลือก ใส่ให้ได้ทั้งสองช่อง
  factory ServiceIconFill.create() => const ServiceIconFill._(
    null,
    SubCategory.entertain,
    SubCategory.entertain,
    false,
    false,
  );

  /// แก้บริการเดิม: หมวดหมู่ที่บันทึกไว้เป็นของผู้ใช้ ไม่ถูกทับ ไอคอนที่มี
  /// อยู่แล้วก็เช่นกัน (รวม key ที่แอปรุ่นนี้ไม่รู้จัก) ไอคอนที่ยังว่างใส่ให้
  /// เมื่อผู้ใช้แก้ชื่อเท่านั้น ไม่ใช่ตอนเปิดฟอร์ม
  factory ServiceIconFill.edit(Subscription subscription) => ServiceIconFill._(
    subscription.icon,
    subscription.category,
    subscription.category,
    subscription.icon != null,
    true,
  );

  /// key ของ catalog หรือ `null` = ตัวอักษรตัวแรกของชื่อ
  final String? icon;
  final SubCategory category;

  /// หมวดก่อนแอปใส่ให้ — กลับมาที่ค่านี้เมื่อชื่อไม่ตรงบริการไหนแล้ว
  final SubCategory _baseCategory;
  final bool _iconChosen;
  final bool _categoryChosen;

  /// บริการที่ชื่อล่าสุดตรง
  final ServiceIcon? _match;

  /// ไอคอนตอนนี้มาจากชื่อที่ตรง catalog ไม่ใช่ผู้ใช้เลือก
  bool get filledIcon => _match != null && !_iconChosen;

  /// หมวดหมู่ตอนนี้มาจากชื่อที่ตรง catalog ไม่ใช่ผู้ใช้เลือก
  bool get filledCategory => _match != null && !_categoryChosen;

  /// บริการที่ใช้ใส่ไอคอนหรือหมวดให้ `null` = ไม่ได้ใส่อะไรให้
  ServiceIcon? get filledFrom => filledIcon || filledCategory ? _match : null;

  /// ผู้ใช้แก้ชื่อเป็น [name]
  ServiceIconFill renamed(String name) {
    final match = matchServiceIcon(name);
    return ServiceIconFill._(
      _iconChosen ? icon : match?.key,
      _categoryChosen ? category : match?.category ?? _baseCategory,
      _baseCategory,
      _iconChosen,
      _categoryChosen,
      match,
    );
  }

  /// ผู้ใช้เลือกไอคอนเองจากตัวเลือก `null` = เลือกตัวอักษร
  ServiceIconFill pickIcon(String? key) => ServiceIconFill._(
    key,
    category,
    _baseCategory,
    true,
    _categoryChosen,
    _match,
  );

  /// ผู้ใช้แตะชิปหมวดหมู่เอง
  ServiceIconFill pickCategory(SubCategory value) =>
      ServiceIconFill._(icon, value, _baseCategory, _iconChosen, true, _match);
}
