# 01: Soft delete + sync_pending + migration v7

**What to build:** เตรียมข้อมูลบนเครื่องให้พร้อม Sync โดยผู้ใช้ไม่เห็นความเปลี่ยนแปลง การลบ Project, Task, Event และ Subscription กลายเป็น soft delete ทั้งของ Guest และ User ทุกการเขียนถูกทำเครื่องหมายว่ายังไม่ได้ขึ้น cloud ลบ Project แล้ว Task/Event ของมันย้ายไปกล่องเข้า และข้อมูลเดิมจาก schema v6 รอดครบ

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] ทุกตารางหลักมี `deleted_at` และ `sync_pending`
- [ ] ลบทุกชนิดเป็น soft delete (ตั้ง `deleted_at`, bump `updated_at`, ตั้ง pending) ทั้ง Guest และ User — ไม่มีเส้นทาง hard delete จาก UI เหลือ
- [ ] ทุก query อ่านใน Space, Time, Sub กรองแถวที่ถูกลบออก (รวม detail, form และ Project picker)
- [ ] create / update / soft delete / claim Guest data ตั้ง `sync_pending = true` และ `updated_at` ใหม่
- [ ] ลบ Project → Task/Event ที่ยังไม่ถูกลบของ Project นั้นย้ายเป็น `project_id = null` ใน transaction เดียว พร้อม bump `updated_at` และ pending
- [ ] Task/Event ที่อ้าง Project ที่ถูก soft delete แสดงในกล่องเข้า (รองรับกรณีลบจากอีกเครื่อง)
- [ ] ไม่มีการ purge แถวที่ถูก soft delete ออกจากเครื่อง (Task จากอีกเครื่องอาจยังอ้าง Project ที่ถูกลบ)
- [ ] การตรวจข้อมูล Guest ก่อน claim (จำนวนและ prompt) ไม่นับแถวที่ถูกลบ — Guest ที่ลบหมดแล้วไม่ถูกถาม
- [ ] v7 มีตาราง pull cursor แยกต่อ User ต่อตาราง (ยังไม่มีใครใช้จนถึง ticket 03 แต่รวมไว้ใน migration นี้เพื่อไม่ต้อง bump schema อีกรอบ)
- [ ] migration v6 → v7: ข้อมูลรอดครบ, `deleted_at = null`, แถวของ User เป็น pending, แถวของ Guest ไม่ pending
- [ ] ทำตามกติกา bump schema ใน `docs/NEXT.md` ครบ 4 ข้อ (snapshot, regenerate migration tests, data-survives test, พิสูจน์ว่าเทสต์กัดจริง)
- [ ] isolation เดิมของ Auth ticket 05 ยังผ่านทั้งหมด
- [ ] `flutter analyze` สะอาด · `flutter test --coverage` ผ่าน · coverage ≥ 80%
