# ฟอร์ม Space ส่งค่าที่ใช้ไม่ได้ลงชั้นข้อมูล

วันที่ตรวจ: 2026-11-06 · สถานะ: แก้และมี regression test แล้ว ยังไม่ได้ลองบนเครื่องจริง

## อาการ

1. **งานใหม่หายเงียบ** — กดบันทึกแล้ว sheet ปิด แต่งานไม่โผล่ ไม่มีข้อความเตือน
2. **รหัสสีเสียถูกบันทึก** — พิมพ์ `#ZZZZZZ` ในช่องกำหนดเองแล้วบันทึกได้ โปรเจกต์กลายเป็นสีเทาของกล่องเข้า
3. **สีที่พิมพ์ไว้ไม่ถูกใช้** — พิมพ์รหัสสี เลือกสีสำเร็จรูป แล้วเปิดช่องกำหนดเองอีกครั้ง ช่องยังโชว์รหัสเดิมแต่บันทึกเป็นสีสำเร็จรูป

## วิธีทำซ้ำ

เคส 1 ต้องให้ `ProjectFilterCubit` ค้าง id ที่ไม่อยู่ในชุดข้อมูลปัจจุบัน เช่น โปรเจกต์ที่กรองอยู่ถูกลบจากอีกเครื่องผ่าน Sync หรือเพิ่งสลับบัญชี แล้วกดปุ่ม + และบันทึก

`SpacePage` จัดการกรณีนี้อยู่แล้วโดยถือเป็น "ทั้งหมด" จอจึงดูปกติ แต่ `openTaskSheet` อ่านค่าดิบจาก cubit ไปเป็นค่าตั้งต้นของฟอร์ม

## หลักฐาน

รัน regression test ก่อนแก้:

```
Bad state: Project does not belong to the active owner.
Found 0 widgets with text "งานที่ต้องไม่หาย"          # เคส 1
Expected: null, Actual: (color: #ZZZZZZ, ...)          # เคส 2
Expected: '#7B61E0', Actual: 'purple'                  # เคส 3
```

## สาเหตุที่ยืนยัน

- เคส 1: ฟอร์มรับ id ที่ไม่มีจริงเป็น `_projectId` → `ensureProjectOwned` โยน `StateError` → launcher เรียกผ่าน `unawaited()` error จึงไม่ถึงผู้ใช้
- เคส 2: ฟอร์มเช็กแค่ขึ้นต้นด้วย `#` และยาว 7 ตัว ไม่เช็กว่าเป็นเลขฐานสิบหก ส่วน `paletteColorOf` ตกเป็นสีกล่องเข้าโดยไม่บอกใคร
- เคส 3: `onOpenCustom` เปิดช่องโดยไม่ดึงค่าในช่องกลับมาเป็นสีที่เลือก

## วิธีแก้

- `task_sheet_launcher.dart` ส่ง `defaultProjectId` เฉพาะเมื่อ id อยู่ในรายการโปรเจกต์จริง กรณีนี้ครอบคลุมตัวกรองกล่องเข้าด้วย
- เคส 2 และ 3 รอบแรกแก้ด้วย regex ในช่องพิมพ์รหัสสี ต่อมาช่องนั้นถูกแทนด้วย `ProjectColorPicker` (ดู [ADR-0006](../adr/0006-space-redesign-diverges-from-prototype.md)) ผู้ใช้จึงพิมพ์รหัสเสียไม่ได้อีก สีที่เลือกไว้กลับมาเมื่อเปิดแผงกำหนดเองซ้ำ
- ข้อมูลเดิมที่เสียอยู่แล้ว เช่น `#ZZZZZZ` เปิดฟอร์มแล้วตั้งต้นเป็นสีแรกของจานสี บันทึกครั้งถัดไปค่าเสียจะหายไป

ไม่มีแนวทางที่ลองแล้วล้มเหลว แก้ได้ในรอบแรก

## ยังไม่ได้แก้

launcher ยังเรียกการบันทึกผ่าน `unawaited()` ถ้าโปรเจกต์หรืองานถูกลบจากอีกเครื่องระหว่างที่ sheet เปิดอยู่ การบันทึกจะล้มเงียบเหมือนเคส 1 เคสนี้ต้องออกแบบการแจ้งข้อผิดพลาดร่วมกับ Time และ Sub จึงไม่อยู่ในรอบนี้ และยังไม่ได้ทำซ้ำเพื่อยืนยัน

## ไฟล์ที่เกี่ยวข้อง

- [task_sheet_launcher.dart](../../lib/features/space/presentation/widgets/task_sheet_launcher.dart)
- [project_form_sheet.dart](../../lib/features/space/presentation/widgets/project_form_sheet.dart)
- [owner_scope.dart](../../lib/core/database/owner_scope.dart)
- [space_page.dart](../../lib/features/space/presentation/pages/space_page.dart)

## การตรวจยืนยัน

```powershell
fvm flutter test test/features/space --plain-name "ตัวกรองค้างเป็นโปรเจกต์ที่ไม่มีแล้ว"
fvm flutter test test/features/space --plain-name "สีเสียจากบั๊กเก่า"
fvm flutter test test/features/space --plain-name "เปิดแผงกำหนดเองซ้ำ"
```

ผลรอบล่าสุด: full suite **706 ผ่าน, 2 ข้าม** และ `flutter analyze` ไม่มี issue เป็นผลของ working tree ณ รอบนั้น
