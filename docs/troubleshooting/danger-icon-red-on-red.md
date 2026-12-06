# ไอคอนออกจากระบบเป็นสีแดงบนพื้นแดง

วันที่ตรวจ: 2026-11-07 · สถานะ: แก้และมี regression test แล้ว ยังไม่ได้ลองบนเครื่องจริง

## อาการ

แถว "ออกจากระบบ" ในแผงตั้งค่ามองไม่เห็นไอคอนในกล่องสี่เหลี่ยม เห็นเป็นกล่องแดงทึบ

## วิธีทำซ้ำ

เข้าสู่ระบบแล้วเปิดแผงตั้งค่า

## หลักฐาน

ได้จากการอ่านโค้ด ไม่ได้ทำซ้ำบนจอก่อนแก้ แถวนี้ใช้ `colorScheme.errorContainer` เป็นพื้นและ `colorScheme.error` เป็นสีไอคอน ส่วน `ColorScheme` ใน `app_theme.dart` ไม่ได้ตั้ง `errorContainer` และซอร์สของ Flutter 3.44.0 เขียนไว้ว่า `Color get errorContainer => _errorContainer ?? error` ภาพที่เรนเดอร์หลังแก้เห็นไอคอนชัด

## สาเหตุที่ยืนยัน

พื้นกับไอคอนได้ค่าสีเดียวกันคือ `0xFFCE4636` ในทั้งสองธีม

## วิธีแก้

`SettingsRow` ใช้ `statusOverdueBg` กับ `statusOverdueFg` ชุดเดียวกับปุ่มลบในฟอร์ม เทสต์ตรวจว่าสองสีไม่เท่ากันทั้งธีมสว่างและมืด

ไม่มีแนวทางที่ลองแล้วล้มเหลว

## ไฟล์ที่เกี่ยวข้อง

- [settings_row.dart](../../lib/core/widgets/settings_row.dart)
- [account_card.dart](../../lib/features/auth/presentation/widgets/account_card.dart) — ปุ่มออกจากระบบท้ายหน้าตั้งค่าใช้คู่สีเดียวกัน (เดิมอยู่ใน `auth_settings_section.dart` ซึ่งถูกลบใน notification ticket 03)
- [app_theme.dart](../../lib/core/theme/app_theme.dart)

## การตรวจยืนยัน

```powershell
fvm flutter test test/core/widgets/settings_row_test.dart --plain-name "แถวอันตราย"
```
