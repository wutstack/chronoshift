# ปิดแผงตั้งค่าระหว่างนำเข้าหรือส่งออก

วันที่ตรวจ: 2026-11-07 · สถานะ: แก้แล้ว ทั้ง error และการแจ้งผล

## อาการ

`ImportCubit` และ `ExportCubit` เกิดและตายกับแผงตั้งค่า ถ้าปิดแผงระหว่างรอ พองานจบจะ `emit` ใส่ cubit ที่ปิดแล้ว ได้ `StateError` ที่ไม่มีใครรับ เพราะเรียกแบบ `unawaited`

## วิธีทำซ้ำ

เทสต์ก่อนแก้: เรียก `export()` หรือ `import()` แล้ว `close()` ก่อนให้งานจบ `Future` จบด้วย error

## สาเหตุที่ยืนยัน

`emit` หลัง `close()` โยน `StateError` และ `emit` ใน `on Object` ก็โยนซ้ำอีกที

## วิธีแก้

ตรวจ `isClosed` ก่อน `emit` ทุกจุดหลัง `await` ตัวงานยังทำต่อจนจบ ไฟล์ยังถูกบันทึกและข้อมูลยังถูกนำเข้า

ไม่มีแนวทางที่ลองแล้วล้มเหลว

## การแจ้งผลเมื่อปิดแผงไปก่อน

`export()` และ `import()` คืนผลสุดท้าย แล้ว `runAndReportOutsideSheet` ตัดสินว่าจะแจ้งที่ไหน แผงยังเปิดอยู่ผลขึ้นในแถวตามเดิม ถ้าปิดไปแล้วจึงแจ้งด้วยแถบลอย

แถบลอยอยู่ใต้ modal ทุกชนิด เวลาตายตัวจึงหมดไปใต้ sheet ได้ `_ReadingTimeMessage` นับเวลาอ่านเองเฉพาะตอน `ModalRoute.isCurrentOf` เป็นจริงและแอปอยู่หน้าจอ กฎเดียวนี้ครอบทั้งงานจบตอนมี modal, modal เปิดทับตอนกำลังแสดง และแอปถูกพับลง หลายผลพร้อมกันเข้าคิวของ `ScaffoldMessenger`

รอบก่อนรอ `Route.popped` แล้วค่อยแสดง แก้ได้แค่จังหวะเริ่ม จึงเอาออก

ใช้ `ModalRoute.isActive` ไม่ใช่ `context.mounted` เพราะระหว่างอนิเมชันปิด widget ยัง mounted อยู่ ผลที่จบช่วงนั้นจะหายไป

ยังไม่ได้ลองกับตัวเลือกไฟล์ของระบบจริง

## อัปเดต 2026-12-07: ตั้งค่าเป็นหน้าเต็ม

notification ticket 03 เปลี่ยนแผงตั้งค่าเป็นหน้าเต็มที่ `/settings` cubit ทั้งสองยังเกิดและตายกับหน้า (`SettingsPage` สร้างเอง) `runAndReportOutsideSheet` ใช้ได้ต่อโดยไม่ต้องแก้ เพราะหน้าของ go_router เป็น `ModalRoute` เหมือนกัน ปิดหน้าแล้ว `isActive` เป็นเท็จ ผลไปขึ้นแถบลอยบน shell เทสต์ "ปิดหน้าตั้งค่าก่อนงานจบ ผลยังต้องถึงผู้ใช้" เปิดหน้าด้วย page route แล้วกดกลับระหว่างรอแทนการปิด sheet

## ไฟล์ที่เกี่ยวข้อง

- [export_cubit.dart](../../lib/features/export/presentation/cubit/export_cubit.dart)
- [import_cubit.dart](../../lib/features/import/presentation/cubit/import_cubit.dart)
- [settings_page.dart](../../lib/features/settings/presentation/pages/settings_page.dart)

## การตรวจยืนยัน

```powershell
fvm flutter test test/features/export/presentation/export_settings_section_test.dart --plain-name "ปิดแผงตั้งค่า"
fvm flutter test test/features/import/presentation/import_settings_section_test.dart --plain-name "ปิดแผงตั้งค่า"
```
