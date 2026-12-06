# ChronoShift

แอปจัดการงานและเวลาส่วนตัว (ภาษาไทย) Flutter + BLoC + drift แบบ offline-first

## ปัญหาที่เคยเจอ — อ่านก่อนเริ่มทุกงาน

- อ่าน [ดัชนีปัญหาและวิธีแก้](docs/troubleshooting/README.md) ก่อนเริ่มทุกงาน
- เมื่อเจอ bug, test ค้าง/ล้ม หรือ build error ให้ค้นอาการและ error ใน `docs/troubleshooting/` และอ่านเคสที่ตรงก่อนทดลองแก้ ตรวจว่าเงื่อนไขยังตรงกับโค้ดปัจจุบัน
- หลังแก้ปัญหา ให้เพิ่มหรืออัปเดตเคสพร้อมหลักฐานและคำสั่งตรวจซ้ำ แล้วอัปเดตดัชนี แยกข้อสันนิษฐานออกจากสาเหตุที่ยืนยันแล้ว

## อ่านก่อนเริ่มทุก ticket

1. `docs/spec-v1.md` — spec ของ v1 เป็นเอกสารหลัก **แทนที่** `spec/CONTEXT.md` ที่เป็นเอกสารส่งมอบจากดีไซน์
2. ถ้าแตะงาน Auth/Account ให้อ่าน `docs/spec-auth.md` เพิ่ม
   ถ้าแตะงาน Sync/RLS, Export/Import หรือ Delete Account ให้อ่าน `docs/done-tickets/syncrls-tickets/spec.md` เพิ่ม
   ถ้าแตะงาน Today (หน้าแรก) ให้อ่าน `docs/done-tickets/today-tickets/spec.md` เพิ่ม
   ถ้าแตะงานหน้าตา ให้อ่าน `docs/done-tickets/pop-bento-tickets/spec.md` (ดีไซน์ Pop Bento ทั้งแอป) และ ADR-0009 เพิ่ม
   ถ้าแตะงานแจ้งเตือน หน้าตั้งค่า หรือ ticket ใน `docs/notification-tickets/` ให้อ่าน `docs/notification-tickets/spec.md` และ ADR-0010 เพิ่ม
3. `CONTEXT.md` — glossary ใช้คำตามนี้ทั้งในโค้ดและบนจอ
4. `docs/adr/` — เหตุผลของ decision หลัก รวมทั้ง offline-first และ Auth/Guest boundary
5. `docs/done-tickets/` — ticket ที่ปิดแล้ว พร้อมผล Android smoke: `tickets/` (v1 ทั้ง 14 ใบ), `auth-tickets/` (Auth/Account), `syncrls-tickets/` (Phase 2 foundation: Sync/RLS → Export/Import → Delete Account), `today-tickets/` (Today หน้าแรก + ปรับหน้าตาชั่วคราว), `dod-followup-tickets/` (แก้ข้อสังเกตจาก DoD ของ v1: รอบบิลต่ออัตโนมัติ, มุมมองวันของ Time ข้ามวัน), `pop-bento-tickets/` (Pop Bento ดีไซน์ใหม่ทั้งแอป 13 ใบ รวมรายการการเคลื่อนไหวทั้งหมดท้าย ticket 12 และ 13) ใช้ดูเหตุผลและหลักฐานของพฤติกรรมที่มีอยู่แล้ว
6. `spec/project/app/*.jsx` คือความจริงเรื่องหน้าตาและกติกา ไม่ใช่เรื่องโครงสร้างโค้ด — อย่าลอกโครง HTML มาเป็น widget (ยกเว้นหน้าตา: ทั้งแอปยึด Pop Bento ตาม ADR-0009 และ ADR-0006/0008 ในส่วนที่ไม่ถูกแทนที่)

## กติกาที่ห้ามแหก

- งาน v1 **ไม่เพิ่ม dependency** นอกรายการใน `docs/spec-v1.md` โดยไม่ถามก่อน; งาน Auth/Account เพิ่มได้เฉพาะ dependency ที่จำเป็นต่อ provider/config ตาม `docs/spec-auth.md` และ ticket ที่กำลังทำ ห้ามพ่วงของที่ไม่เกี่ยว; งาน `docs/done-tickets/syncrls-tickets/` เพิ่มได้เฉพาะ `file_picker` (ticket 07) นอกนั้นถามก่อน; งาน `docs/done-tickets/today-tickets/` ไม่เพิ่ม dependency; งาน `docs/done-tickets/pop-bento-tickets/` ไม่เพิ่ม dependency (ฟอนต์ Prompt เป็นไฟล์ asset ไม่ใช่แพ็กเกจ); งาน `docs/notification-tickets/` เพิ่มได้เฉพาะ `flutter_local_notifications`, `timezone`, `flutter_timezone` (ticket 01, ADR-0010) นอกนั้นถามก่อน
- **ไม่ hardcode สีหรือขนาดตัวอักษรใน widget** ทุกอย่างมาจาก `AppTheme` / จานสีใน `core/theme`
- **กติกาโดเมนอยู่ในชั้น domain เป็น Dart ล้วน** ไม่ใช่ในวิดเจ็ต และรับ "วันนี้" เป็นพารามิเตอร์เสมอ
- **repository อ่านข้อมูลคืนเป็น `Stream`** จาก `watch()` ของ drift ไม่ใช่ `Future`
- **ห้าม cache "วันนี้" ไว้ในตัวแปรระดับโมดูล**
- **v1 เดิมไม่มีแนวคิด "ผู้ใช้"** ตาม ADR-0002; เมื่อแตะงาน Auth/Account ให้ใช้ model `Guest` / `User` / `Account` จาก `CONTEXT.md` และ `docs/spec-auth.md` แทน
- ทุก ticket ต้องมาพร้อมเทสต์ CI บังคับ coverage 80%

## คำสั่งที่ใช้บ่อย

```
dart run build_runner build --delete-conflicting-outputs   # ต้องรันหลังแก้ freezed/drift
flutter analyze
flutter test --coverage
```
