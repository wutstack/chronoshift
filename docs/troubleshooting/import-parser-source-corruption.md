# Import parser มี helper ซ้ำ / timestamp regex ถูก escape ผิด

**วันที่:** 2026-10-01
**สถานะ:** แก้แล้วด้วย automated regression

## อาการ

ระหว่าง code review ของ Ticket 08 Import JSON:

- `flutter analyze lib/features/import test/features/import` ฟ้อง syntax/duplicate definition จำนวนมากท้าย `drift_import_repository.dart`
- หลังเอา block ซ้ำออก Import test ยัง reject ไฟล์ Export ที่ถูกต้องด้วย `FormatException`
- ข้อความ error แสดง literal `$field` แทนชื่อ field จริง

## วิธีทำซ้ำ

```
fvm flutter analyze lib\features\import test\features\import
fvm flutter test test\features\import\data\drift_import_repository_test.dart
```

ก่อนแก้ analyzer พบ source ที่ไม่สมบูรณ์และ helper ซ้ำบริเวณท้ายไฟล์; หลังตัด block ซ้ำออก round-trip Export → Import ยังล้มที่ timestamp validation

## หลักฐานและสาเหตุที่ยืนยัน

ไฟล์มีสำเนา helper parser ชุด `_nullableTimestamp/_date/_nullableDate/_dayTime/_enumValue/_formatDate` ซ้ำต่อท้าย พร้อมเศษ statement ที่ไม่อยู่ในฟังก์ชัน จึง compile ไม่ได้

ใน `_timestamp` regex ถูกเขียนเป็น raw string ที่ escape end anchor เป็น `\$` ทำให้ matcher มองหาอักขระ `$` จริงแทนท้ายข้อความ และข้อความ exception escape interpolation เป็น `\$field` ทำให้ผู้ใช้/เทสต์ไม่เห็นชื่อ field

## วิธีแก้

- ลบ helper block ซ้ำและเศษ source ที่ค้างท้ายไฟล์
- ใช้ end anchor `$` ใน regex โดยไม่ escape
- คืน string interpolation ของ `$field`
- คง round-trip Export → Import เป็น regression สำหรับ valid UTC timestamps
- เพิ่ม assertion ว่า zone-less `updated_at` ถูก reject และ error ระบุ `updated_at`

## แนวทางที่ลองแล้วไม่ได้ผล

การ replace string แบบ escape หลายชั้นไม่เปลี่ยน raw regex ตามที่ตั้งใจ จึงแก้บรรทัดเป้าหมายจาก source ที่อ่านจริงแทน แล้วอ่านกลับมายืนยันก่อนรัน test

## ไฟล์ที่เกี่ยวข้อง

- `lib/features/import/data/drift_import_repository.dart`
- `test/features/import/data/drift_import_repository_test.dart`

## คำสั่งตรวจซ้ำ

```
fvm flutter test test\features\import\data\drift_import_repository_test.dart
```

ผลหลังแก้: 15 tests ผ่านทั้งหมด รวม round-trip และ timestamp regression
