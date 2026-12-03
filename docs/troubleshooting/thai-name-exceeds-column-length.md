# ชื่อภาษาไทยยาวเกินคอลัมน์แล้วหายเงียบ

วันที่ตรวจ: 2026-11-06 ฟอร์มโปรเจกต์และงาน, 2026-11-07 ฟอร์มนัดหมายและบริการ · สถานะ: แก้ครบทั้งสี่ฟอร์มและมี regression test แล้ว ยังไม่ได้ลองบนเครื่องจริง

## อาการ

กรอกชื่อภาษาไทยยาว ๆ แล้วกดบันทึก ปุ่มกดได้ปกติ sheet ปิด แต่รายการไม่โผล่ และไม่มีข้อความเตือน

## วิธีทำซ้ำ

เปิดฟอร์มโปรเจกต์ใหม่ พิมพ์ `ที่` 41 ครั้ง แล้วกดบันทึก (เห็น 41 ตัว แต่ฐานข้อมูลนับ 123 หน่วย)

## หลักฐาน

รันผ่านแอปจริงกับ drift in-memory ก่อนแก้:

```
accepted length=123
The following InvalidDataException was thrown running a test
sheet still open=false
project visible=false
```

ลองฟอร์มอื่นที่ใช้ `maxLength: 200` ด้วย `ที่` 67 ครั้ง ระดับฟอร์มเท่านั้น ไม่ได้ลงฐานข้อมูล:

```
task accepted=201 limit=200 saved=201
event accepted=201 limit=200 saved=201
subscription accepted=201 limit=200 saved=201
```

## สาเหตุที่ยืนยัน

ตัวนับสองชั้นนับคนละหน่วย

- `TextField.maxLength` ใช้ `LengthLimitingTextInputFormatter` ซึ่งนับ `text.characters.length` คือตัวที่ตาเห็น (grapheme cluster)
- `withLength(max: 120)` ของ drift นับ `String.length` คือ UTF-16 สระบนและวรรณยุกต์ไทยนับแยกหน่วย "ที่" จึงเป็น 3 หน่วย
- ค่าที่ผ่านช่องกรอกไปได้จึงโดน `InvalidDataException` ตอน insert ซึ่ง launcher เรียกผ่าน `unawaited()` ผู้ใช้จึงไม่เห็น error

คอมเมนต์เดิมในฟอร์มบอกว่า `maxLength` กันเคสนี้ แต่กันได้เฉพาะข้อความที่ 1 grapheme = 1 หน่วย เช่น ภาษาอังกฤษ

## วิธีแก้

ทุกฟอร์มเลิกใช้ `maxLength` แล้วตรวจด้วย `validateName` ใน `core/domain/name_rules.dart` ซึ่งนับ `trim().length` ตามหน่วยเดียวกับ drift:

- เกินเพดาน (โปรเจกต์ 120, งาน นัดหมาย และบริการ 200) ปุ่มบันทึกปิด ขึ้นข้อความเตือนและตัวนับ เช่น `123/120`
- ตัวนับโผล่เมื่อเหลือที่น้อยกว่า 20 หน่วย
- ไม่ตัดข้อความที่วางมาทิ้ง ผู้ใช้เลือกแก้เองได้

ไม่มีแนวทางที่ลองแล้วล้มเหลว ส่วน `LengthLimitingTextInputFormatter` ตัดทิ้งโดยไม่ได้ลอง เพราะจากซอร์สมันนับ grapheme เหมือน `maxLength`

## ยังไม่ได้แก้

- launcher ยังเรียกการบันทึกผ่าน `unawaited()` ดู [ฟอร์ม Space ส่งค่าที่ใช้ไม่ได้](space-form-sends-unusable-values.md)

## ไฟล์ที่เกี่ยวข้อง

- [name_rules.dart](../../lib/core/domain/name_rules.dart)
- [app_sheet.dart](../../lib/core/widgets/app_sheet.dart)
- [project_form_sheet.dart](../../lib/features/space/presentation/widgets/project_form_sheet.dart)
- [task_form_sheet.dart](../../lib/features/space/presentation/widgets/task_form_sheet.dart)
- [event_form_sheet.dart](../../lib/features/time/presentation/widgets/event_form_sheet.dart)
- [subscription_form_sheet.dart](../../lib/features/sub/presentation/widgets/subscription_form_sheet.dart)
- [app_database.dart](../../lib/core/database/app_database.dart)

## การตรวจยืนยัน

```powershell
fvm flutter test test/core/domain/name_rules_test.dart
fvm flutter test test/features/space/presentation/project_widgets_test.dart --plain-name "ชื่อไทยนับตามที่ฐานข้อมูลนับ"
fvm flutter test test/features/space/presentation/project_widgets_test.dart --plain-name "ชื่อไทยยาวเกินคอลัมน์"
fvm flutter test test/features/space/presentation/task_widgets_test.dart --plain-name "ชื่องานไทยนับตามที่ฐานข้อมูลนับ"
fvm flutter test test/features/time/presentation/event_form_sheet_test.dart --plain-name "ชื่อไทยนับตามที่ฐานข้อมูลนับ"
fvm flutter test test/features/sub/presentation/sub_widgets_test.dart --plain-name "ชื่อไทยนับตามที่ฐานข้อมูลนับ"
```

ผลรอบล่าสุด: full suite **706 ผ่าน, 2 ข้าม**, `flutter analyze` ไม่มี issue และ `tool/check_coverage.dart` 94.5% เป็นผลของ working tree ณ รอบนั้น
