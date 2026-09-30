# 06: Android smoke — sync สองเครื่อง

**What to build:** พิสูจน์บนเครื่องจริงสองเครื่องกับ Supabase project จริงว่า Sync ทำงานตามที่สัญญาไว้ในสถานการณ์ใช้งานจริง

**Blocked by:** 04: ขยาย sync ไป Task / Event / Subscription; 05: ตัวกระตุ้น sync อัตโนมัติ

**Status:** done

## Verification scope decision

เดิม Ticket 06 ระบุ manual checklist 9 กลุ่ม แต่หลัง Ticket 03/04/05 ปิดครบแล้ว มีหลาย scenario ที่ถูกพิสูจน์บน real Android + real Supabase ด้วย precondition/expected result เดียวกันอยู่แล้ว จึง **reuse manual evidence เดิมแทนการรันซ้ำ** และเหลือเฉพาะ gap ที่ยังไม่เคยพิสูจน์แบบ end-to-end บนอุปกรณ์จริง

รายละเอียดเหตุผล, evidence mapping และขั้นตอนที่ยังต้องทำอยู่ใน:

`06-sync-two-device-android-smoke-checklist.md`

การปรับ scope นี้ไม่ลด requirement: exact race/fault ที่ production UI สร้างอย่าง deterministic ไม่ได้ยังใช้ automated tests ของ Ticket 03/04/05 เป็นหลักฐาน และ manual Ticket 06 จะเน้น conflict/convergence, offline pending recovery และ all-table multi-user cloud isolation ที่ยังเป็น gap.

## Checklist

- [x] migration จาก Ticket 02 ถูกใช้กับ Supabase project จริงแล้ว — มี real Supabase smoke ผ่านใน Ticket 03/04
- [x] เขียน detailed manual checklist: `06-sync-two-device-android-smoke-checklist.md`

### Covered by prior manual evidence — ไม่รันซ้ำ

- [x] เครื่อง A สร้าง Project/Task/Event/Subscription → เครื่อง B เห็นหลัง sync — Ticket 04 Scenario 1 + Ticket 05 Scenario 5
- [x] ลบ Project → Task/Event ไปกล่องเข้าบนอีกเครื่อง — Ticket 04 Scenario 3
- [x] Guest claim แล้วข้อมูลขึ้น cloud — Ticket 04 Scenario 5
- [x] ข้อมูล Guest ที่ไม่ claim ไม่ขึ้น User cloud — Ticket 03 Scenario 6 + Ticket 05 Scenario 2/7
- [x] ติดตั้งใหม่/เครื่องใหม่ ล็อกอิน → ข้อมูลลงมาครบ — Ticket 04 Scenario 1 ใช้ clean Device B
- [x] สถานะ sync success/failure/retry/Guest ถูกต้อง — Ticket 03 Scenario 7 + Ticket 04 Scenario 6
- [x] User A/B local isolation + manual sync ระดับ Project ผ่าน — Ticket 03 Scenario 8 + Auth Ticket 05

### Manual gap ของ Ticket 06 — ยังต้องทำ

- [x] แก้ Task เดียวกันสองเครื่อง → ตัวที่แก้ทีหลังชนะทั้งสองเครื่อง
- [x] ลบ Task บนเครื่องหนึ่ง แล้วอีกเครื่องแก้ทีหลัง → edit ใหม่กว่าชนะและทั้งสองเครื่อง converge — cleanup regression ghost Inbox row ผ่าน Android rerun หลัง fix แล้ว
- [x] ปิดเน็ตบน A แล้วเขียน Project/Task/Event/Subscription หลายรายการ → เปิดเน็ต + resume → ขึ้น cloud อัตโนมัติโดยไม่ manual sync บน A
- [x] User B บน shared Device A sync ทั้ง 4 tables → clean Device B ต้องไม่เห็น/pull User A rows และกลับกัน

### Finalization

- [x] Manual Android smoke ผ่านครบตาม `06-sync-two-device-android-smoke-checklist.md` — 2026-09-30
- [x] ไม่พบ data loss / wrong-owner data / duplicate / stale relation / unexpected logout
- [x] บั๊ก ghost Inbox ที่พบระหว่าง Scenario 2 ถูกแก้, มี regression test และบันทึกใน `docs/troubleshooting/sync-ghost-inbox-after-project-child-delete.md`; Android rerun ผ่านแล้ว
