# widget test: เปลี่ยน session หลัง `pumpWidget` แล้วจอไม่เปลี่ยน

วันที่ตรวจ: 2026-12-03 · สถานะ: เลี่ยงได้ สาเหตุเชิงกลไกยังเป็นข้อสันนิษฐาน

## อาการ

ใน widget test ของแผงบัญชี เรียก `repository.emitSession(AppAuthSession.authenticated(...))` หลัง `tester.pumpWidget(...)` แล้ว `tester.pump()` ค่า `cubit.state.user` เปลี่ยนแล้ว แต่จอยังเป็นหน้า Guest เทสต์ที่หาแถว "ลบบัญชี" จึงล้มว่าไม่เจอ widget

## วิธีทำซ้ำ

1. สร้าง `AuthCubit` และเรียก `cubit.initialize()` ใน `setUp` ตามแบบใน `auth_widgets_test.dart`
2. ใน `testWidgets` เรียก `pumpWidget` ก่อน แล้วค่อย `repository.emitSession(...)` และ `tester.pump()`
3. ค้นข้อความที่มีเฉพาะตอนเข้าสู่ระบบแล้ว

## หลักฐาน

พิมพ์ค่าหลัง `pump()` ได้แบบนี้ state เป็น User แล้ว แต่ข้อความบนจอยังเป็น Guest

```
DEBUG user-a AppAuthSessionStatus.offline [บัญชี, ใช้แบบ Guest ต่อได้เต็มรูปแบบ, ..., เข้าสู่ระบบด้วย Google, กลับ]
```

## สาเหตุ

ยืนยันแล้ว: เกิดเฉพาะเมื่อ `initialize()` ซึ่ง subscribe `watchSession()` ถูกเรียกใน `setUp` และ session เปลี่ยนหลังวาดจอแล้ว ถ้าเปลี่ยนก่อน `pumpWidget` หรือ state เปลี่ยนจากการแตะในเทสต์ จอได้ state ใหม่ตามปกติ

ข้อสันนิษฐาน ยังไม่ได้ไล่ source: ตัวฟังของ cubit ทำงานใน zone ของ `setUp` ซึ่งอยู่นอก fake async การ emit จากตัวฟังนั้นจึงตั้ง microtask ส่ง state ไว้ใน zone จริง ซึ่ง `tester.pump()` ไม่ระบาย

## วิธีเลี่ยง

- เปลี่ยน session ก่อน `pumpWidget` ดู helper `signIn` ใน `delete_account_widgets_test.dart`
- ถ้าต้องเปลี่ยนหลังวาดจอ ให้ทำใน `tester.runAsync(...)` แล้วค่อย `pump()` แบบเทสต์ตัวอักษร 1.3 เท่าใน `auth_widgets_test.dart`

## แนวทางที่ลองแล้วไม่ได้ผล

- เรียก `tester.pump()` หลัง emit ทันที

## ไฟล์ที่เกี่ยวข้อง

- [delete_account_widgets_test.dart](../../test/features/auth/presentation/delete_account_widgets_test.dart)
- [auth_widgets_test.dart](../../test/features/auth/presentation/auth_widgets_test.dart)

## การตรวจยืนยัน

```
flutter test test/features/auth/presentation/delete_account_widgets_test.dart
```

ผล 2026-12-03: `+14: All tests passed!` หลังย้ายการเปลี่ยน session ไปก่อน `pumpWidget`
