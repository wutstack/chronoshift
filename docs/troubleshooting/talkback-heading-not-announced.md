# TalkBack ไม่ประกาศหัวข้อเป็น Heading

วันที่ตรวจ: 2026-12-04 · สถานะ: แก้แล้ว ตรวจด้วย TalkBack 16 บน Pixel AVD (Android 16) และมี automated regression

## อาการ

หัวข้อที่ครอบด้วย `Semantics(header: true)` ถูก TalkBack อ่านเป็นข้อความธรรมดา ไม่มีคำว่า "Heading" ต่อท้าย ผู้ใช้ TalkBack จึงข้ามไปตามหัวข้อไม่ได้ จุดที่เจอคือหัวหมวดในแผงตั้งค่า ("ข้อมูล", "การแสดงผล", "เกี่ยวกับแอป") และหัวข้อในขั้นตอนลบบัญชี

widget test ที่ตรวจ `isHeader: true` ผ่านตลอด เพราะตรวจแค่ฝั่ง Flutter

## วิธีทำซ้ำ

เปิด TalkBack แล้วแตะหัวข้อหนึ่งครั้ง วิธีแตะจาก adb ให้ TalkBack อ่านโดยไม่กดปุ่ม ดู [ขับ TalkBack ผ่าน adb](driving-talkback-over-adb.md)

## หลักฐาน

ก่อนแก้ ข้อความที่ TalkBack พูดจาก log `Speaking fragment text`:

```
ข้อมูล
การแสดงผล
สิ่งที่จะถูกลบถาวร
ยืนยันการลบบัญชี
```

log ของ TalkBack ระบุ `role=ROLE_NONE` ส่วนหัวหมวด "Controls" ในหน้าตั้งค่าของ TalkBack เองถูกอ่านเป็น `Controls, Heading, 6 of 19` จึงยืนยันได้ว่า TalkBack รุ่นนี้พูด Heading ให้ heading ของ Android ปกติ

## สาเหตุ

ยืนยันจาก source ของ engine ใน Flutter 3.44 (`AccessibilityBridge.java`):

```java
if (Build.VERSION.SDK_INT >= API_LEVELS.API_28) {
  result.setHeading(semanticsNode.headingLevel > 0);
}
```

Android ตั้ง `isHeading` จาก `headingLevel` อย่างเดียว ไม่ดู flag `isHeader` แต่ `Semantics(header: true)` ตั้งแค่ flag และปล่อย `headingLevel` เป็น 0

## วิธีแก้

ใส่ `headingLevel` คู่กับ `header: true` ทุกจุด และคง `header: true` ไว้ให้ iOS:

```dart
Semantics(
  header: true,
  headingLevel: 2,
  child: Text(title),
)
```

หัวข้อในแผงหรือ sheet ใช้ระดับ 2 ส่วน Android ไม่สนใจว่าเป็นระดับไหน ขอแค่มากกว่า 0

เทสต์ใหม่ตรวจ `tester.getSemantics(...).getSemanticsData().headingLevel` ว่ามากกว่า 0 เพราะ matcher `isSemantics` ยังไม่มีพารามิเตอร์ `headingLevel`

## หลังแก้

```
ข้อมูล|Heading
การแสดงผล|Heading
สิ่งที่จะถูกลบถาวร|Heading
สิ่งที่ไม่ถูกลบ|Heading
ยืนยันการลบบัญชี|Heading
```

## แนวทางที่ลองแล้วไม่ได้ผล

ไม่มี

## ไฟล์ที่เกี่ยวข้อง

- [settings_page.dart](../../lib/features/settings/presentation/pages/settings_page.dart) — แผงตั้งค่าแบบ bottom sheet ถูกแทนด้วยหน้าเต็ม `settings_page.dart` ใน notification ticket 03 (2026-12-07) หัวข้อ "ตั้งค่า" เป็น `headingLevel: 1` หัวหมวดเป็น 2
- [delete_account_sheet.dart](../../lib/features/auth/presentation/widgets/delete_account_sheet.dart)
- [app_test.dart](../../test/app_test.dart)
- [delete_account_widgets_test.dart](../../test/features/auth/presentation/delete_account_widgets_test.dart)

## การตรวจยืนยัน

```
flutter test test/app_test.dart test/features/auth/presentation/delete_account_widgets_test.dart
```

ผล 2026-12-04: ก่อนแก้ เทสต์ heading ทั้งสองตัวล้มด้วย `Expected: a value greater than <0> Actual: <0>` หลังแก้ `+32: All tests passed!` ชุดเต็มผ่าน 964 ข้าม 2 coverage 95.2%
