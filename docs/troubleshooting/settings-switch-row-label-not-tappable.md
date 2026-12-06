# แถวสวิตช์ในแผงตั้งค่ารับแตะแค่ที่สวิตช์

วันที่ตรวจ: 2026-12-05 · สถานะ: แก้ + automated regression + ตรวจบน Pixel AVD (เจอระหว่าง Android smoke ของ pop-bento ticket 02)

## อาการ

ในแผงตั้งค่า แตะที่ข้อความ "ซ่อนแท็บ Subscription" หรือคำอธิบายใต้มัน แล้วค่าไม่เปลี่ยน ต้องแตะที่ตัวสวิตช์ทางขวาเท่านั้น ผู้ใช้ที่แตะชื่อแถวตามความเคยชินของแถวสวิตช์บน Android จะเข้าใจว่าแตะไม่ติด

screen reader ไม่โดน เพราะแถวรวม semantics กับสวิตช์ไว้แล้ว แตะสองครั้งที่โหนดของแถวก็สลับได้

## วิธีทำซ้ำ (ก่อนแก้)

1. เปิดแผงตั้งค่า
2. แตะที่ข้อความ "ซ่อนแท็บ Subscription"
3. `uiautomator dump` ของแถวยังเป็น `checked="false"` แถบล่างยังมี Sub

## สาเหตุ (ยืนยันจากโค้ด)

`settings_sheet.dart` สร้างแถวด้วย `SettingsRow(trailing: Switch(...))` โดยไม่ส่ง `onTap` แถวจึงเป็น "แถวเฉย ๆ" (`MergeSemantics` ไม่มี `InkWell`) มีแค่ `Switch` ที่รับแตะ จะส่ง `onTap` ให้แถวแบบเดิมก็ไม่ได้ เพราะทางนั้นใช้ `Semantics(button: true, excludeSemantics: true)` ซึ่งตัดสถานะเปิด/ปิดของสวิตช์ทิ้ง screen reader จะได้ยินแถวเป็นปุ่มที่ไม่บอกสถานะ

## วิธีแก้

เพิ่ม `SettingsRow.toggle(value:, onChanged:, activeColor:)` ใน `lib/core/widgets/settings_row.dart` แถวสร้าง `Switch` เอง และห่อทั้งแถวด้วย `InkWell(excludeFromSemantics: true)` ที่สลับค่า ภายใต้ `MergeSemantics` เดิม แตะตรงไหนของแถวก็สลับ ส่วน screen reader ยังได้โหนดเดียวที่มีชื่อแถว สถานะเปิด/ปิด และ action แตะของสวิตช์ แตะที่ตัวสวิตช์ตรง ๆ สวิตช์ชนะการชิงท่าทาง จึงสลับครั้งเดียว

แถว "ซ่อนแท็บ Subscription" ใน `settings_sheet.dart` เปลี่ยนมาใช้ `SettingsRow.toggle`

## เจออีกที่: แถว "ต่ออายุอัตโนมัติ" ในฟอร์ม Subscription (2026-12-06)

Android smoke ของ pop-bento ticket 09: แตะที่ชื่อแถว "ต่ออายุอัตโนมัติ" ในฟอร์มแล้ว `checked` ยังเป็น `false` สาเหตุเดียวกัน `_AutoRenewField` ใน `subscription_form_sheet.dart` เป็น `MergeSemantics` + `Row(… Switch)` ที่มีแค่ `Switch` รับแตะ มีมาตั้งแต่ v1 แต่เดิมการ์ดใน Sub มีปุ่มสลับของตัวเอง ticket 09 ย้ายปุ่มนั้นเข้าฟอร์ม แถวนี้จึงเป็นที่เดียวที่สลับได้

แก้ด้วยวิธีเดียวกับ `SettingsRow.toggle`: พื้นของแถวเป็น `Material` และห่อเนื้อด้วย `InkWell(excludeFromSemantics: true, onTap: () => onChanged(!value))` ภายใต้ `MergeSemantics` เดิม ไม่ได้ย้ายไปใช้ `SettingsRow.toggle` เพราะหน้าตาและคำอธิบายของแถวต่างกัน และ ticket 11 จะสร้างฟอร์มนี้ใหม่บนโครงฟอร์มร่วม

Regression: `sub_widgets_test.dart` "แตะที่ชื่อหรือคำอธิบายของแถวต่ออายุก็สลับได้" (เปลี่ยน `onTap` เป็น `null` แล้วล้ม) ตรวจบน Pixel AVD build release แล้ว แตะที่ชื่อแถวก็สลับ

## แนวทางที่ลองแล้วไม่ได้ผล

- ส่ง `onTap` ให้ `SettingsRow` เดิม — ไม่ได้ลองจริง ตัดทิ้งจากการอ่านโค้ด เพราะ `excludeSemantics` ตัดสถานะของสวิตช์ (ดูสาเหตุ)

## ไฟล์ที่เกี่ยวข้อง

- `lib/core/widgets/settings_row.dart`
- `lib/features/settings/presentation/pages/settings_page.dart` (แผงตั้งค่าแบบ bottom sheet ถูกแทนด้วยหน้าเต็ม `settings_page.dart` ใน notification ticket 03 (2026-12-07) แถวยังเป็น `SettingsRow.toggle`)
- `test/core/widgets/settings_row_test.dart` (กลุ่ม "แถวสวิตช์")
- `test/app_test.dart` ("แตะที่ชื่อแถว "ซ่อนแท็บ Subscription" ก็ซ่อน Sub")
- `docs/done-tickets/pop-bento-tickets/02-today-and-shell-android-smoke.md` ข้อ 8

## การตรวจยืนยัน

```
flutter test test/core/widgets/settings_row_test.dart test/app_test.dart test/ui_regression_test.dart
```

- ผ่านทั้งหมด (+124) · ทั้งโปรเจกต์ +1165 ผ่าน coverage 96.0%
- เอา `onTap` ของแถวออก: เทสต์แตะชื่อแถวแดง 2 ตัว · ให้แผงตั้งค่ากลับไปใช้ `trailing: Switch`: เทสต์ของแอปแดง
- เอา `excludeFromSemantics` ออกแล้วเทสต์ยังผ่าน: ทั้งสองทางสลับครั้งเดียวเท่ากัน ค่านี้แค่กำหนดว่า action ของ screen reader มาจากสวิตช์ ไม่ได้กันบั๊กที่มองเห็นได้
- Pixel AVD (build release): แตะที่ชื่อแถว `checked` เป็น `true` แตะที่คำอธิบายกลับเป็น `false` แถวยังเป็นโหนดเดียวที่ `checkable="true"` และมีชื่อกับคำอธิบายครบ ไม่ได้เปิด TalkBack ฟังซ้ำหลังแก้
