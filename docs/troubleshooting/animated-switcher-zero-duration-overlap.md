# ลดการเคลื่อนไหวแล้ว `AnimatedSwitcher` ยังค้างเนื้อหาเดิมหนึ่งเฟรม

วันที่ตรวจ: 2026-12-03 · สถานะ: แก้ในขั้นตอนลบบัญชีแล้ว ยังไม่ได้ตรวจจุดอื่น

## อาการ

เปิด `disableAnimations` แล้วแตะ "ต่อไป" ในขั้นตอนลบบัญชี หลัง `pump()` หนึ่งครั้ง ยังมีข้อความของขั้นเดิมอยู่ใน tree คู่กับขั้นใหม่ ผู้ใช้ที่ลดการเคลื่อนไหวจะเห็นสองขั้นซ้อนกันหนึ่งเฟรม

## วิธีทำซ้ำ

ใช้ `AnimatedSwitcher(duration: disableAnimations ? Duration.zero : ...)` สลับ child แล้ว `tester.pump()` ครั้งเดียว ค้นข้อความของ child เดิม

## หลักฐาน

เทสต์ "ลดการเคลื่อนไหว เปลี่ยนขั้นทันทีไม่มีอนิเมชัน" ล้ม:

```
Expected: no matching candidates
  Actual: _TextWidgetFinder:<Found 1 widget with text "สิ่งที่จะถูกลบถาวร"
```

## สาเหตุ

ยืนยันจากเทสต์ว่า duration ศูนย์ยังเก็บ child เดิมไว้หลัง `pump()` ครั้งแรก ยังไม่ได้ไล่ source ของ `AnimatedSwitcher` ว่าเอาออกตรงไหน

## วิธีแก้

เมื่อ `MediaQuery.disableAnimationsOf(context)` เป็นจริง ให้คืน child ตรง ๆ ไม่ผ่าน `AnimatedSwitcher` ดู `_StepTransition` ใน `delete_account_sheet.dart`

`AnimatedContainer`, `AnimatedSize` และ `AnimatedRotation` ที่ตั้ง duration ศูนย์ไม่มีปัญหานี้ เพราะไม่มี child สองตัว

## ยังไม่ได้ตรวจ

`space_page.dart` ใช้ `AnimatedSwitcher` กับ duration ศูนย์แบบเดียวกัน น่าจะค้างหนึ่งเฟรมเหมือนกัน แต่ยังไม่ได้เขียนเทสต์ยืนยัน

## แนวทางที่ลองแล้วไม่ได้ผล

- ตั้ง `duration: Duration.zero` อย่างเดียว

## ไฟล์ที่เกี่ยวข้อง

- [delete_account_sheet.dart](../../lib/features/auth/presentation/widgets/delete_account_sheet.dart)
- [space_page.dart](../../lib/features/space/presentation/pages/space_page.dart)

## การตรวจยืนยัน

```
flutter test test/features/auth/presentation/delete_account_widgets_test.dart --plain-name "ลดการเคลื่อนไหว เปลี่ยนขั้นทันที"
```

ผล 2026-12-03: ผ่านหลังเปลี่ยนเป็น `_StepTransition`
