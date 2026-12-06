# 02: ข้อมูลเตือนรายนัด/รายบริการ และวันตัดเงินล่าสุด — schema v9, sync และ export รุ่น 3

**What to build:** เพิ่ม `reminderMinutes` กับ `alarm` ให้ Event และ `reminderDays` กับ `lastBilledDate` ให้ Subscription ตั้งแต่ Drift ถึง Supabase ให้ซิงก์และ export/import ได้ ข้อมูลเดิมได้ค่าตั้งต้นของช่องเตือนทั้งในเครื่องและบน cloud ช่องเตือนยังไม่มี UI (ฟอร์มมาใน 05 และ 07) ส่วน `lastBilledDate` ใช้ทันทีกับยอด "ตัดเงินจริงในเดือน…" ของ Sub และ Today เพื่อแก้ข้อสังเกตจาก dod-followup 01 (เจ้าของงานให้รวมในใบนี้ 2026-12-06)

**Blocked by:** —

**Status:** ready

- [ ] `Event.reminderMinutes` (`int?`, 1–1440), `Event.alarm` (`bool`, ค่าตั้งต้น `false`), `Subscription.reminderDays` (`int?`, 0–30), `Subscription.lastBilledDate` (`DateTime?` วันที่ไม่มีเวลา) ตรวจช่วงค่าในชั้น domain แบบ `assertValidTravelMinutes`
- [ ] Drift: คอลัมน์ `events.reminder_minutes`, `events.alarm`, `subscriptions.reminder_days`, `subscriptions.last_billed_date` และ `schemaVersion` 9 ตามกติกาใน `docs/NEXT.md` ครบ 4 ข้อ แถวเดิมได้ 15 / `false` / 1 / `null` และไม่ตั้ง `sync_pending` ใหม่ ระวังตารางที่เกิดหลัง v1 แบบเงื่อนไข `from >= 4` ของ v8
- [ ] Supabase: migration ใหม่ใน `supabase/migrations/` ตาม `spec.md` (ค่าตั้งต้นของช่องเตือน CHECK ช่วงค่า `last_billed_date date null`) เทสต์ pgTAP ของคอลัมน์ ค่าตั้งต้น CHECK และ insert ที่ไม่มีช่องใหม่ RLS เดิมยังผ่าน
- [ ] sync ส่งและรับทั้งสี่ช่อง (`supabase_sync_remote.dart`) contract test ผ่าน (`npx --yes supabase db reset` ก่อนรันในเครื่อง) รวมเคสตั้ง `null` แล้วซิงก์เป็น `null`
- [ ] repository และ use case สร้าง/แก้รับช่องใหม่ การแก้ไขเดิมผ่าน `copyWith` ไม่ทำค่าหาย
- [ ] export เป็น `version` 3 ทุกแถวมีช่องใหม่ (รวม `null`) import รับ `{1, 2, 3}` รุ่น 1/2 ได้ค่าตั้งต้น (`lastBilledDate` เป็น `null`) รุ่น 3 ปฏิเสธทั้งไฟล์เมื่อชนิดผิดหรือค่านอกช่วง
- [ ] domain: ตั้ง `lastBilledDate` ตอนบันทึกที่ทำให้วันตั้งต้นของชุดรอบบิลเปลี่ยนขณะที่ชุดเดิมต่ออัตโนมัติ ตามกติกาใน `spec.md` หัวข้อ ข้อมูล (วันตัดเงินล่าสุด) ทั้งจากฟอร์ม Subscription และทุกทางที่บันทึกบริการ
- [ ] ยอด "ตัดเงินจริงในเดือน…" (`subscription_summary.dart` ซึ่ง Today ใช้ด้วย) นับ `lastBilledDate` ตามกติกาใน `spec.md` รายวันคงกติกาเดิม แก้คอมเมนต์ของ `_chargedThisMonth` ให้ตรงกติกาใหม่
- [ ] เทสต์ domain ครบกรณีใน `spec.md` รวมลำดับเหตุการณ์ Spotify จาก smoke ของ dod-followup 01 (ปิด → ยัง ฿603, เปิดกลับ → ยัง ฿603, เดือนถัดไปไม่นับซ้ำ)
- [ ] อัปเดต `docs/supabase-deployment.md` ถ้าขั้นตอน deploy เปลี่ยน และเพิ่มบรรทัดใน `docs/done-tickets/dod-followup-tickets/01-auto-renew-rolls-billing-date-android-smoke.md` ว่าทางเลือก (ค) ทำแล้วที่ ticket นี้
- [ ] พิสูจน์ว่าเทสต์ใหม่จับได้จริง (ถอด migration step, ไม่ส่ง/ไม่รับช่องใน sync, ไม่เขียนช่องใน export, รับค่านอกช่วงใน import, ไม่นับ `lastBilledDate`, นับซ้ำ แล้วเห็นแดง)
- [ ] Android smoke (มีผลบนจอที่ยอดของเดือน): ลำดับเหตุการณ์ Spotify ด้วยนาฬิกาของ AVD, ยอดบน Sub และ Today ตรงกัน, ซิงก์ช่องใหม่ไปอีกเครื่อง, export แล้ว import กลับครบ
- [ ] `flutter analyze` สะอาด · tests ผ่าน · coverage ≥ 80% · workflow `ci` ทั้งสอง job ผ่าน

**อ้างอิง:** `spec.md` หัวข้อ ข้อมูล · ADR-0010 · ADR-0005 · `docs/done-tickets/pop-bento-tickets/10-service-icon-data.md` (แนวเดียวกัน) · `docs/done-tickets/dod-followup-tickets/01-auto-renew-rolls-billing-date-android-smoke.md` (ข้อสังเกตใหม่)
