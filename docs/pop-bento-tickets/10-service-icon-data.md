# 10: ข้อมูลไอคอนบริการ — schema, sync, export และ catalog

**What to build:** เพิ่มช่อง `icon` ให้ Subscription ตั้งแต่ Drift ถึง Supabase ให้ซิงก์และ export/import ได้ และทำ catalog บริการที่คนไทยใช้บ่อยในชั้น domain พร้อมการจับคู่ชื่อ ticket นี้ยังไม่มี UI (ไอคอนบนจอมาใน 11)

**Blocked by:** —

**Status:** ready

- [ ] `Subscription.icon` (`String?`) เป็น key ของ catalog หรือ `null`
- [ ] Drift: `subscriptions.icon TEXT NULL` และ `schemaVersion` 8 ตามกติกาใน `docs/NEXT.md` ครบ 4 ข้อ: snapshot ใหม่ใน `drift_schemas/`, regenerate `test/core/database/generated_migrations/`, migration test ที่พิสูจน์ว่าข้อมูลเดิมรอด และพิสูจน์ว่าถอด migration step แล้วเทสต์แดง
- [ ] Supabase: migration ใหม่ใน `supabase/migrations/` เพิ่มคอลัมน์ `icon text null`, เทสต์ pgTAP ของคอลัมน์และ RLS เดิมยังผ่าน วิธีตรวจและ deploy ตาม `docs/supabase-deployment.md`
- [ ] sync ส่งและรับ `icon` (`supabase_sync_remote.dart`) contract test ของ sync ผ่าน (`npx --yes supabase db reset` ก่อนรันในเครื่อง)
- [ ] export เป็น `version` 2 ที่มี `icon` ส่วน import รับทั้งรุ่น 1 (ไอคอนเป็น `null`) และรุ่น 2 เทสต์ไฟล์ทั้งสองรุ่น
- [ ] catalog ในชั้น domain (Dart ล้วน): key, ชื่อ, ชื่อเรียกอื่น, สีแบรนด์, ตัวอักษร, สีตัวอักษร, หมวดตั้งต้น ครบ 25 บริการตาม `spec.md` ตัวอักษรบนสีแบรนด์ผ่าน 3:1 (ตัวอักษรใหญ่หนา) มีเทสต์
- [ ] จับคู่ชื่อ: ไม่สนตัวพิมพ์ ช่องว่าง และเครื่องหมาย เทียบกับชื่อและชื่อเรียกอื่น รวมชื่อไทยที่ใช้บ่อย คืน `null` เมื่อไม่ตรง และ key ที่ไม่รู้จักหาไม่เจอแบบไม่ล้ม
- [ ] อัปเดต `docs/supabase-deployment.md` ถ้าขั้นตอน deploy เปลี่ยน
- [ ] `flutter analyze` สะอาด · tests ผ่าน · coverage ≥ 80% · workflow `ci` ทั้งสอง job ผ่าน

**อ้างอิง:** `spec.md` หัวข้อ Sub (ไอคอนบริการ) · ADR-0009 · `docs/adr/0005-sync-soft-delete-lww-server-cursor.md` · `docs/done-tickets/syncrls-tickets/` 02, 04, 07, 08
