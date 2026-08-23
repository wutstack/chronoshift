# ChronoShift

แอปจัดการงานและเวลาส่วนตัว (ภาษาไทย) Flutter + BLoC + drift แบบ offline-first

## อ่านก่อนเริ่มทุก ticket

1. `docs/spec-v1.md` — spec ของ v1 เป็นเอกสารหลัก **แทนที่** `spec/CONTEXT.md` ที่เป็นเอกสารส่งมอบจากดีไซน์
2. `CONTEXT.md` — glossary ใช้คำตามนี้ทั้งในโค้ดและบนจอ
3. `docs/adr/` — ทำไม v1 ถึงไม่มี auth, ไม่มี Supabase, ไม่มีการแจ้งเตือน
4. `.scratch/chronoshift-v1/issues/` — ticket ทั้ง 14 ใบ ทำตามลำดับ blocked-by
5. `spec/project/app/*.jsx` คือความจริงเรื่องหน้าตาและกติกา ไม่ใช่เรื่องโครงสร้างโค้ด — อย่าลอกโครง HTML มาเป็น widget

## กติกาที่ห้ามแหก

- **ไม่เพิ่ม dependency** นอกรายการใน `docs/spec-v1.md` โดยไม่ถามก่อน
- **ไม่ hardcode สีหรือขนาดตัวอักษรใน widget** ทุกอย่างมาจาก `AppTheme` / จานสีใน `core/theme`
- **กติกาโดเมนอยู่ในชั้น domain เป็น Dart ล้วน** ไม่ใช่ในวิดเจ็ต และรับ "วันนี้" เป็นพารามิเตอร์เสมอ
- **repository อ่านข้อมูลคืนเป็น `Stream`** จาก `watch()` ของ drift ไม่ใช่ `Future`
- **ห้าม cache "วันนี้" ไว้ในตัวแปรระดับโมดูล**
- **ไม่มีแนวคิด "ผู้ใช้" ใน v1** ไม่มี user_id ไม่มีหน้า login ไม่มีปุ่มออกจากระบบ
- ทุก ticket ต้องมาพร้อมเทสต์ CI บังคับ coverage 80%

## คำสั่งที่ใช้บ่อย

```
dart run build_runner build --delete-conflicting-outputs   # ต้องรันหลังแก้ freezed/drift
flutter analyze
flutter test --coverage
```
