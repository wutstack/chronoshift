# Ticket 04 — Android manual smoke: sync all tables

Ticket: `04-sync-all-tables.md`

**วันที่ทดสอบ:** 2026-09-30

## สรุปผล

| รายการ | ผล |
| --- | --- |
| Scenario 1 — sync ครบ 4 ตาราง | PASS |
| Scenario 2 — edit ข้ามเครื่อง | PASS |
| Scenario 3 — Project delete → Inbox | PASS |
| Scenario 4 — offline delete + Task ใหม่ | PASS |
| Scenario 5 — Guest claim → cloud | PASS |
| Scenario 6 — Sync status | PASS |
| Automated-only / manual N/A | PASS โดย automated verification |
| **Manual smoke รวม** | **PASS** |

เป้าหมายของ smoke นี้คือพิสูจน์เส้นทางจริงบน Android + Supabase สำหรับ requirement ของ Ticket 04 ที่ automated test อย่างเดียวไม่พิสูจน์เรื่อง UI, lifecycle, network ของเครื่องจริง และการเห็นข้อมูลข้าม installation/device

## Prerequisites / config

- Android 2 เครื่องจริง หรือ Android จริง 1 เครื่อง + emulator 1 ตัว โดยเรียกเป็น **Device A** และ **Device B**
- ทั้งสองเครื่องติดตั้ง build จาก working tree เดียวกัน และเริ่มด้วย app data ที่ควบคุมได้
- ใช้ Google account เดียวกันบน A/B เพื่อให้เป็น Supabase User เดียวกัน
- Supabase project ที่ deploy migrations ของ Phase 2 แล้ว และ Google provider ใช้งานได้
- Flutter build/run ต้องมี `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, และ `GOOGLE_WEB_CLIENT_ID` ตาม auth setup ของ repo; ห้ามใส่ Google OAuth client secret ใน app/dart-define
- ทั้งสองเครื่องต้องมีอินเทอร์เน็ตสำหรับขั้น sync เว้นแต่ scenario ระบุให้ offline
- Settings > Account ต้องเห็นสถานะ User และปุ่ม **ซิงก์ตอนนี้** หลัง sign-in; Guest ต้องไม่เห็น Sync controls
- ก่อนเริ่ม จดชื่อ test data ตาม checklist ให้ตรงตัว เพื่อแยกจากข้อมูลเดิมได้ง่าย

> ถ้าใช้ Supabase production project ให้ใช้ test account/test data ที่ลบภายหลังได้ ห้ามแก้ RLS, DB row, timestamp หรือยิง malformed row เพื่อทำ fault injection บน production เพียงเพื่อผ่าน smoke นี้

## Reset / preparation rule

แต่ละ scenario ให้เริ่มจาก state ที่ระบุเอง ไม่ต้องล้างข้อมูลของ scenario ก่อนหน้าถ้า scenario นั้นอ้างต่อกัน แต่ห้ามใช้ข้อมูลชื่อเดียวกับข้อมูลส่วนตัวจริง

เมื่อต้องการพิสูจน์ “เครื่องใหม่/ไม่มี local rows” ให้ Clear storage ของ ChronoShift บน Device B จาก Android Settings > Apps > ChronoShift > Storage > Clear storage แล้วเปิดใหม่และ sign-in Google account เดิม ห้าม Clear storage Device A ถ้า scenario ยังต้องใช้ข้อมูลบน A

หลังแตะ **ซิงก์ตอนนี้** ให้รอจนสถานะ syncing หายและ Account แสดง successful sync/เวลา sync ล่าสุดก่อนตรวจผล ห้ามถือว่าแค่กดปุ่มแล้วคือผ่าน

---

## Scenario 1 — baseline: sync ครบ Project / Task / Event / Subscription ไปเครื่องใหม่

### เตรียมข้อมูล

1. Clear storage ของ Device B แล้วเปิด ChronoShift แต่ยังไม่ต้องสร้างข้อมูล
2. Device A sign-in เป็น User test account
3. บน A สร้าง Project ชื่อ `T04-P-BASE`
4. ใน Project นี้สร้าง Task ชื่อ `T04-T-BASE`
5. สร้าง Event ชื่อ `T04-E-BASE` และผูกกับ `T04-P-BASE`
6. สร้าง Subscription ชื่อ `T04-S-BASE`
7. ตรวจว่าทั้ง 4 รายการเห็นได้ตาม Lens ปกติบน A

### กดบน Android

1. A: Settings > Account
2. แตะ **ซิงก์ตอนนี้**
3. รอ sync จบโดยไม่มี failure
4. B: เปิด app และ sign-in Google account เดียวกับ A
5. ถ้า automatic sync หลัง sign-in ยังทำงานอยู่ ให้รอจนจบ
6. B: Settings > Account > แตะ **ซิงก์ตอนนี้** อีกครั้ง
7. กลับไปตรวจ Space, Time และ Sub บน B

### Expected

- B เห็น `T04-P-BASE`, `T04-T-BASE`, `T04-E-BASE`, `T04-S-BASE`
- Task/Event ยังชี้ Project `T04-P-BASE` ถูกต้อง
- ไม่มี duplicate จากการ sync ซ้ำ
- Account ไม่แสดง partial failure

**PASS:** ทั้ง 4 ตารางมาถึง B พร้อม relation ที่ถูกต้องและไม่มี duplicate  
**FAIL:** ขาดรายการใดรายการหนึ่ง, Task/Event หลุด Project โดยไม่มีเหตุ, duplicate, sync ค้าง หรือขึ้น failure

- [x] Scenario 1 PASS

---

## Scenario 2 — edit ข้ามเครื่องและ sync กลับ

### เตรียมข้อมูล

ใช้ข้อมูลจาก Scenario 1 และให้ A/B online

### กดบน Android

1. B แก้ Task `T04-T-BASE` เป็น `T04-T-EDIT-B`
2. B แก้ Event `T04-E-BASE` เป็น `T04-E-EDIT-B`
3. B แก้ Subscription `T04-S-BASE` เป็น `T04-S-EDIT-B`
4. B: Settings > Account > **ซิงก์ตอนนี้** และรอจบ
5. A: Settings > Account > **ซิงก์ตอนนี้** และรอจบ
6. A เปิดแต่ละ Lens ตรวจชื่อ

### Expected

A เห็นชื่อที่แก้จาก B ครบทั้ง Task/Event/Subscription และ Project/relations เดิมไม่เสีย

**PASS:** การแก้ทั้งสามชนิด round-trip B → cloud → A สำเร็จ  
**FAIL:** ค่าเก่ากลับมา, บาง table ไม่มา, relation หาย หรือเกิด duplicate

- [x] Scenario 2 PASS

---

## Scenario 3 — ลบ Project บน A แล้ว Task/Event ต้องไป Inbox บน B

นี่คือ requirement สำคัญและครอบ regression เรื่อง reconciliation หลัง pull

### เตรียมข้อมูล

1. A สร้าง Project `T04-P-DELETE`
2. ใต้ Project สร้าง Task `T04-T-INBOX`
3. สร้าง Event `T04-E-INBOX` ผูก Project เดียวกัน
4. A sync
5. B sync
6. ยืนยัน B เห็น Project + Task + Event และทั้ง Task/Event อยู่ใต้ Project ก่อนลบ

### กดบน Android

1. A ลบ Project `T04-P-DELETE` ด้วย UI ปกติและยืนยันการลบ
2. A: Settings > Account > **ซิงก์ตอนนี้** รอจบ
3. B: Settings > Account > **ซิงก์ตอนนี้** **หนึ่งครั้ง** รอจบ
4. B กลับไป Space/Time แล้วหา `T04-T-INBOX` และ `T04-E-INBOX`

### Expected

- B ไม่แสดง Project `T04-P-DELETE`
- Task `T04-T-INBOX` ไม่หาย และอยู่ Inbox/ไม่มี Project
- Event `T04-E-INBOX` ไม่หาย และไม่มี Project
- ต้องถูกต้องหลัง B sync รอบแรก ไม่ต้องกด sync รอบที่สอง
- sync การย้าย child เป็น Inbox ต้องไม่ถูก server LWW ทำให้ relation เก่าฟื้นกลับมา

**PASS:** Project หาย แต่ Task/Event รอดและเป็น Inbox หลัง sync รอบเดียว  
**FAIL:** child หาย, ยังชี้ Project ที่ถูกลบ, Project ฟื้น, หรือต้อง sync รอบสองจึงถูก

- [x] Scenario 3 PASS

---

## Scenario 4 — A ลบ Project ตอน offline ขณะ B เพิ่ม Task ใหม่

นี่คือ race ที่ Ticket ระบุโดยตรงและเป็น regression หลักของ reconciliation/LWW

### เตรียมข้อมูล

1. A online สร้าง Project `T04-P-RACE`
2. A sync แล้ว B sync
3. ยืนยันทั้ง A/B เห็น Project นี้
4. ปิด network ของ **A เท่านั้น** ด้วย Airplane mode หรือปิด Wi-Fi/mobile data
5. B ต้องยัง online

### กดบน Android

1. A ขณะ offline: ลบ `T04-P-RACE`
2. ยืนยัน app ยังใช้งานต่อได้และไม่ sign-out เพราะ network หาย
3. B: สร้าง Task `T04-T-LATE` เข้า `T04-P-RACE`
4. B: **ซิงก์ตอนนี้** รอสำเร็จ
5. เปิด network ของ A กลับ
6. A: **ซิงก์ตอนนี้** รอสำเร็จ
7. ตรวจ A: `T04-P-RACE` ต้องถูกลบ และ `T04-T-LATE` ต้องเห็นใน Inbox
8. B: **ซิงก์ตอนนี้** หนึ่งครั้ง รอสำเร็จ
9. ตรวจ B

### Expected

- การลบ Project ของ A ไม่ทำให้ Task ใหม่จาก B หาย
- หลัง convergence ทั้ง A และ B ไม่เห็น Project `T04-P-RACE`
- ทั้งสองเครื่องเห็น `T04-T-LATE` ใน Inbox
- A ไม่ถูก sign-out เพียงเพราะ offline
- Task ต้องไม่เด้งกลับไปชี้ Project ที่ tombstone แล้ว

**PASS:** ทั้งสองเครื่อง converge เป็น Project deleted + Task preserved in Inbox  
**FAIL:** Task หาย, Project ฟื้น, Task ยังอยู่ใต้ Project ที่ลบ, คนละเครื่องเห็น state คนละแบบหลัง sync จบ หรือ A ถูก sign-out จาก network failure

- [x] Scenario 4 PASS

---

## Scenario 5 — Guest claim แล้วข้อมูลทั้ง 4 ชนิดขึ้น cloud

### เตรียมข้อมูล

ใช้ Device A โดย sign-out ให้เป็น Guest ก่อน ถ้ามี Guest data เดิมที่ไม่เกี่ยวข้องให้ใช้ชื่อด้านล่างแยกให้ชัด

### กดบน Android

1. ขณะ Guest สร้าง Project `T04-G-P`
2. สร้าง Task `T04-G-T` ใต้ Project
3. สร้าง Event `T04-G-E` ผูก Project
4. สร้าง Subscription `T04-G-S`
5. Settings > Account > sign-in Google test account
6. เมื่อ app เสนอ Guest-data claim ให้เลือก **claim/ย้ายข้อมูล Guest มาเป็นบัญชีนี้**
7. หลัง claim จบ เข้า Settings > Account > **ซิงก์ตอนนี้**
8. รอ sync สำเร็จ
9. Clear storage ของ B เพื่อให้ไม่มี local copy จาก scenario ก่อนหน้า แล้วเปิดใหม่
10. B sign-in Google account เดียวกัน
11. B **ซิงก์ตอนนี้** และรอจบ
12. ตรวจ Space/Time/Sub บน B

### Expected

B ดาวน์โหลด `T04-G-P`, `T04-G-T`, `T04-G-E`, `T04-G-S` ได้ครบ แสดงว่าการ claim ทำให้ rows เป็น User-owned + pending และ sync ขึ้น cloud จริง

**PASS:** claimed data ครบทั้ง 4 ชนิดมาถึง clean Device B  
**FAIL:** claim เห็นได้เฉพาะ A, ขาดบาง table, relation เสีย หรือ B ไม่ได้ข้อมูล

- [x] Scenario 5 PASS

---

## Scenario 6 — Sync status บน Android

### เตรียมข้อมูล

User signed in, online และมีข้อมูลที่ sync ได้ตามปกติ

### กดบน Android

1. เปิด Settings > Account
2. ตรวจว่ามี **ซิงก์ตอนนี้**
3. แตะปุ่ม
4. สังเกตสถานะระหว่าง sync และหลังสำเร็จ
5. กลับไป Lens หลัก (Space/Time/Sub)
6. sign-out กลับ Guest แล้วเปิด Settings > Account อีกครั้ง

### Expected

- User เห็น Sync controls ใน Account
- ระหว่าง sync มีสถานะว่ากำลัง sync และหลังสำเร็จมี last-successful-sync information
- Sync status ไม่ไปโผล่รกใน Lenses
- Guest ไม่เห็น Sync controls

**PASS:** UI ตรง behavior ข้างต้นและใช้งานได้จริงบน Android  
**FAIL:** Guest มี sync, Lens มี sync status, ปุ่มกดไม่ได้, status ค้าง หรือ success ไม่อัปเดต

- [x] Scenario 6 PASS

---

## Regression / fault scenarios — automated-only / Manual N/A

**Manual result: N/A — ไม่บังคับทำบน production Android; ใช้ automated verification แทน**

รายการต่อไปนี้สำคัญ แต่การสร้าง state ด้วยการแก้ DB/RLS/timestamp หรือบังคับ race บน production device มีความเสี่ยงและไม่ควรเป็น manual release gate ของ Ticket 04:

1. **Rejected row ต้องไม่หยุดแถวอื่น และ rejected row ต้องยัง pending** — พิสูจน์ด้วย `test/features/sync/all_tables_sync_test.dart` (rejected-row behavior) และ Supabase batch-failure/per-row isolation ใน `test/features/sync/supabase_sync_remote_contract_test.dart`.
2. **owner เปลี่ยนกลาง push/reconciliation ต้องหยุด ไม่เขียนต่อใต้ identity เก่า** — พิสูจน์ด้วย `test/features/sync/project_sync_service_test.dart` และ regression owner-change ใน `test/features/sync/all_tables_sync_test.dart`.
3. **device clock ผิดแต่ pull ไม่ตกหล่น เพราะใช้ server cursor** — พิสูจน์ด้วย `test/features/sync/project_sync_service_test.dart` test `server cursor, not client clock, finds later server changes`.
4. **edit ระหว่าง push ต้องยัง pending** — พิสูจน์ด้วย `test/features/sync/project_sync_service_test.dart` test `edit during push stays pending`.
5. **exact LWW edit/edit และ edit/delete ordering** — automated two-device tests ใช้ timestamp ที่ deterministic จึงพิสูจน์กติกาได้ดีกว่าการพยายามกด Android ให้ต่างกันระดับเวลา; ครอบใน `test/features/sync/all_tables_sync_test.dart` และ Project LWW ใน `test/features/sync/project_sync_service_test.dart`.
6. **Supabase contract/RLS-level malformed or wrong-owner write** — ใช้ local Supabase contract/database tests ไม่แก้ production DB เพื่อสร้าง invalid row.

> **แก้ไขข้อเท็จจริง (2026-12-05):** ข้อ 1 และ 6 อ้าง `supabase_sync_remote_contract_test.dart` แต่เทสต์นั้นไม่เคยรันผ่านใน CI จนถึง 2026-12-05 เพราะล้มที่ `signUp` ด้วย assert ของ PKCE ก่อนถึงโค้ด sync หลังแก้ใน `ca9210d` ผ่านครบทั้งสองเทสต์ (CI run `47494344040`) จึงเพิ่งเป็นหลักฐานจริงตั้งแต่วันนั้น ดู `docs/troubleshooting/contract-test-pkce-async-storage.md` ส่วน pgTAP ของ RLS ผ่านมาตลอด

## Final manual gate

Ticket 04 manual smoke ถือว่า **PASS** เมื่อ Scenario 1–6 ผ่านทั้งหมด และไม่มี data loss, wrong-owner data, duplicate จาก sync, stale Project relation หรือ unexpected sign-out ระหว่าง network interruption

- [x] Manual Android smoke Scenario 1–6 ผ่านครบ
- [x] ไม่มี data loss / duplicate / stale Project relation ที่พบระหว่าง smoke
- [x] ผล manual smoke ได้รับการยืนยันเมื่อ 2026-09-30
