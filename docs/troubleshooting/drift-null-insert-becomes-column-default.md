# บันทึก "ไม่เตือน" (null) แล้วอ่านกลับได้ค่าตั้งต้นของคอลัมน์

วันที่ตรวจ: 2026-12-06 (notification ticket 02) · สถานะ: แก้ + automated regression ก่อนปล่อย ยังไม่เคยหลุดถึงผู้ใช้

## อาการ

สร้างนัดผ่าน `EventRepositoryImpl.create(reminderMinutes: null)` (ตั้งว่าไม่เตือน) แล้วอ่านกลับได้ `reminderMinutes == 15` บริการที่สร้างด้วย `reminderDays: null` อ่านกลับได้ `1` ส่วนการแก้ไข (`update`) เป็น `null` ได้ตามปกติ

## วิธีทำซ้ำ

คอลัมน์ที่ "เป็น null ได้ และมีค่าตั้งต้นที่ไม่ใช่ null" เช่น

```dart
IntColumn get reminderMinutes =>
    integer().nullable().withDefault(const Constant(15))();
```

แล้ว insert ด้วยแถวแบบ data class:

```dart
await db.into(db.events).insert(row); // row.reminderMinutes == null
```

## หลักฐาน

เทสต์ `ช่องเตือน (v9) เก็บไม่เตือน (null) กับปลุก แล้วอ่านกลับได้` ใน `test/features/time/data/event_repository_impl_test.dart` ล้มตอนเขียนครั้งแรก: `Expected: null Actual: <15>` และเทสต์คู่กันของบริการ `Expected: [null, 0] Actual: [1, 0]`

## สาเหตุ

`insert` ของ drift แปลง data class เป็นคอลัมน์ด้วย `toColumns(nullToAbsent: true)` ค่า `null` จึงกลายเป็น "ไม่ระบุคอลัมน์นี้" แล้ว SQLite ใส่ `DEFAULT` ให้ ส่วน `update` ของ repository ใช้ `toCompanion(false)` อยู่แล้ว ค่า `null` จึงถูกเขียนตรง ๆ ได้

คอลัมน์เดิมทุกตัวในแอปเป็นแบบใดแบบหนึ่ง (null ได้แต่ไม่มีค่าตั้งต้น หรือมีค่าตั้งต้นแต่ null ไม่ได้) ปัญหานี้จึงไม่เคยโผล่จนมี `events.reminder_minutes` กับ `subscriptions.reminder_days` ใน v9

## วิธีแก้

insert ด้วย companion ที่ถือ `null` เป็นค่าจริง:

```dart
await db.into(db.events).insert(row.toCompanion(false));
```

แก้ทั้ง `EventRepositoryImpl.create` และ `SubscriptionRepositoryImpl.create` ทางอื่นที่เขียนแถว (pull ของ sync, import) ใช้ `EventsCompanion.insert(reminderMinutes: Value(x))` อยู่แล้ว `Value(null)` จึงเขียน null ได้

ถ้าเพิ่มคอลัมน์ที่ null ได้และมีค่าตั้งต้นอีก ให้ค้นทุก `.insert(` ที่ส่ง data class ของตารางนั้น

## แนวทางที่ลองแล้วไม่ได้ผล

ไม่มี

## ไฟล์ที่เกี่ยวข้อง

- [event_repository_impl.dart](../../lib/features/time/data/repositories/event_repository_impl.dart)
- [subscription_repository_impl.dart](../../lib/features/sub/data/repositories/subscription_repository_impl.dart)
- [app_database.dart](../../lib/core/database/app_database.dart)

## การตรวจยืนยัน

```
flutter test test/features/time/data/event_repository_impl_test.dart test/features/sub/data/subscription_repository_impl_test.dart
```

หลังแก้: `+44: All tests passed!`
