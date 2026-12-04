# Ticket 01 — Manual Android Smoke: Soft delete + sync_pending + migration v7

เอกสารนี้ใช้ตรวจ Ticket 01 บน Android จริง หลัง automated review/verification ผ่านแล้ว โดยยึด requirement ใน `01-soft-delete-sync-pending.md`, phase spec และ ownership invariant ใน `docs/spec-auth.md`

> เป้าหมายของ manual smoke คือยืนยันพฤติกรรมที่ผู้ใช้เห็นจริง: การลบยังดูเหมือนลบตามปกติ, tombstone ไม่โผล่กลับใน Space/Time/Sub หรือ picker/form, การลบ Project ไม่ทำลาย Task/Event แต่ย้ายเป็น Inbox, Guest claim ไม่นับของที่ลบแล้ว และ account isolation ไม่ถอยหลัง

## Prerequisites / config

### Build และอุปกรณ์

- Android จริง 1 เครื่อง
- working tree ล่าสุดของ Ticket 01
- Flutter ผ่าน FVM ตาม repo
- สำหรับ Smoke 1–5 ที่เป็น Guest CRUD ไม่ต้องมี network และไม่ต้องมี Supabase/Google config
- สำหรับ Smoke 6–8 ที่ใช้ User/claim ให้ build ด้วย:
  - `SUPABASE_URL`
  - `SUPABASE_PUBLISHABLE_KEY`
  - `GOOGLE_WEB_CLIENT_ID`
- Google test account A อย่างน้อย 1 บัญชี; Smoke isolation ใช้ account B เพิ่มอีก 1 บัญชี
- ห้ามใส่ Google Web Client Secret ใน Flutter หรือ `--dart-define`

ตัวอย่าง PowerShell:

```powershell
fvm flutter run `
  --dart-define=SUPABASE_URL=<YOUR_SUPABASE_URL> `
  --dart-define=SUPABASE_PUBLISHABLE_KEY=<YOUR_PUBLISHABLE_KEY> `
  --dart-define=GOOGLE_WEB_CLIENT_ID=<YOUR_WEB_CLIENT_ID>
```

### กติกาการเตรียมข้อมูล

เพื่อไม่ให้ scenario ปนกัน ให้ตั้งชื่อข้อมูลด้วย prefix ของ scenario เช่น `T1-S1 Project`. ก่อนแต่ละ scenario ให้จดว่า active identity เป็น Guest/User A/User B และตรวจ Space/Time/Sub ก่อนเริ่ม

ถ้าต้องการ baseline สะอาดจริง ให้ใช้ Android Settings > Apps > ChronoShift > Storage > Clear storage แล้วเปิดแอปใหม่เป็น Guest **เฉพาะเครื่อง QA ที่ยอมล้างข้อมูลได้**. อย่าทำบนเครื่องที่มีข้อมูลจริงที่ต้องเก็บ

---

## Smoke 1 — Guest: soft delete ของ Project/Task/Event/Subscription ต้องหายจาก UI แต่แอปยังใช้งานต่อได้

### เตรียมข้อมูล

1. เริ่มเป็น Guest
2. สร้าง Project `T1-S1 Project`
3. สร้าง Task `T1-S1 Task Delete` ใน Project
4. สร้าง Task `T1-S1 Task Keep` ใน Project
5. สร้าง Event วันนี้ชื่อ `T1-S1 Event Delete` ผูก Project
6. สร้าง Event วันนี้ชื่อ `T1-S1 Event Keep` ผูก Project
7. สร้าง Subscription `T1-S1 Sub Delete`
8. สร้าง Subscription `T1-S1 Sub Keep`
9. ตรวจว่าทุกรายการเห็นตามปกติก่อนเริ่มลบ

### ขั้นตอนบน Android

1. เปิด Task `T1-S1 Task Delete` แล้วลบตาม flow ปกติ
2. กลับ Space และสลับ filter/Project ตามที่ UI มี
3. เปิด Time วันที่สร้าง Event แล้วลบ `T1-S1 Event Delete`
4. ออกจาก Time แล้วกลับเข้าวันเดิม
5. เปิด Sub แล้วลบ `T1-S1 Sub Delete`
6. ออกจาก Sub แล้วกลับเข้า
7. Force-stop ChronoShift จาก Android Settings แล้วเปิดใหม่
8. ตรวจ Space, Time, Sub ซ้ำ

### Expected

- รายการที่ลบทั้งสามชนิดต้องไม่กลับมาใน list/detail/form หลัง navigation หรือ restart
- `Task Keep`, `Event Keep`, `Sub Keep` ต้องยังอยู่และแก้ไขได้
- ไม่มี crash, stale card, picker entry หรือ detail ของรายการที่ลบโผล่กลับมา
- การลบยังรู้สึกเหมือน delete ปกติสำหรับผู้ใช้ ไม่มี UI ใหม่เกี่ยวกับ `deleted_at`/`sync_pending`

### PASS / FAIL

**ผล Smoke 1:** [x] PASS

**PASS:** รายการที่ลบหายตลอดหลัง restart และรายการที่ไม่ได้ลบยังครบ  
**FAIL:** tombstone กลับมาใน UI, เปิด detail ของของที่ลบได้, รายการอื่นหายตาม, หรือเกิด crash

---

## Smoke 2 — ลบ Project ต้องย้าย Task/Event ที่ยัง active ไป Inbox โดยไม่ทำลายข้อมูล

### เตรียมข้อมูล

1. เป็น Guest
2. สร้าง Project `T1-S2 Project Delete`
3. สร้าง Task `T1-S2 Child Task` ผูก Project
4. สร้าง Event วันนี้ `T1-S2 Child Event` ผูก Project
5. สร้าง Project `T1-S2 Other Project`
6. สร้าง Task/Event อย่างละหนึ่งใน Other Project เพื่อเป็น control
7. เปิด Space/Time ยืนยัน relation ทั้งหมดก่อนลบ

### ขั้นตอนบน Android

1. เปิด `T1-S2 Project Delete`
2. ลบ Project และยืนยันตาม UI
3. กลับหน้า Space
4. ตรวจว่า Project ที่ลบหาย
5. เปิด Inbox/มุมมองทั้งหมด แล้วหา `T1-S2 Child Task`
6. เปิด Task แก้ไขและตรวจ Project field
7. เปิด Time วันที่ของ `T1-S2 Child Event`
8. เปิด Event แก้ไขและตรวจ Project field
9. ตรวจ `T1-S2 Other Project` และ children
10. Force-stop แล้วเปิดใหม่ ตรวจข้อ 4–9 ซ้ำ

### Expected

- Project ที่ลบไม่ปรากฏใน Space หรือ Project picker
- Child Task ยังอยู่ครบ แต่เป็น Inbox/ไม่มี Project
- Child Event ยังอยู่ครบ แต่เป็น Inbox/ไม่มี Project
- เนื้อหาอื่นของ Task/Event ไม่หายเพราะลบ Project
- Other Project และ children ไม่ถูกแตะ
- หลัง restart ผลต้องเหมือนเดิม

### PASS / FAIL

**ผล Smoke 2:** [x] PASS

**PASS:** Project หาย แต่ active Task/Event ของมันรอดและกลายเป็น Inbox; control data ไม่เปลี่ยน  
**FAIL:** child หาย, ยังชี้ Project ที่ลบ, Project ที่ลบยังเลือกได้, หรือ Project อื่นถูกกระทบ

---

## Smoke 3 — Tombstone ต้องไม่หลุดผ่าน Project picker/detail/form

### เตรียมข้อมูล

1. เป็น Guest
2. สร้าง Project `T1-S3 Deleted Project`
3. สร้าง Project `T1-S3 Active Project`
4. ลบ `T1-S3 Deleted Project`

### ขั้นตอนบน Android

1. เปิดฟอร์มสร้าง Task
2. เปิด Project picker
3. ตรวจรายชื่อ Project
4. ยกเลิกฟอร์ม
5. เปิดฟอร์มสร้าง Event
6. เปิด Project picker
7. ตรวจรายชื่อ
8. สร้าง Task/Event ใหม่โดยเลือก `T1-S3 Active Project`
9. เปิดฟอร์มแก้ไข Task/Event ที่สร้าง แล้วเปิด picker ซ้ำ
10. Force-stop/restart และตรวจ picker อีกครั้ง

### Expected

- `T1-S3 Deleted Project` ต้องไม่ปรากฏใน picker ทุกจุด
- `T1-S3 Active Project` ต้องยังเลือกได้
- form/detail ต้องไม่พาผู้ใช้กลับไปเห็น Project tombstone

### PASS / FAIL

**ผล Smoke 3:** [x] PASS

**PASS:** tombstoned Project ถูกซ่อนทุก read surface ที่เข้าถึงได้จาก UI  
**FAIL:** Project ที่ลบแล้วยังเลือก/แสดงใน picker, detail หรือ form

---

## Smoke 4 — Delete แล้วสร้าง/แก้รายการอื่นต่อทันที ต้องไม่ทำให้ของที่ลบฟื้น

### เตรียมข้อมูล

1. เป็น Guest
2. สร้าง Task `T1-S4 Deleted Task`
3. สร้าง Task `T1-S4 Survivor`

### ขั้นตอนบน Android

1. ลบ `T1-S4 Deleted Task`
2. ทันทีหลังลบ แก้ชื่อ `T1-S4 Survivor` เป็น `T1-S4 Survivor Edited`
3. สร้าง Task ใหม่ `T1-S4 New Task`
4. สลับ Lens ไป Time/Sub แล้วกลับ Space
5. Force-stop และเปิดใหม่

### Expected

- Deleted Task ไม่ฟื้น
- Survivor Edited และ New Task อยู่ครบ
- UI ไม่ค้างกับข้อมูลก่อน delete

### PASS / FAIL

**ผล Smoke 4:** [x] PASS

**PASS:** state หลัง local writes ต่อเนื่องคงที่หลัง navigation/restart  
**FAIL:** deleted row ฟื้น, write ใหม่หาย, หรือ UI แสดง stale state

---

## Smoke 5 — ลบข้อมูล Guest ทั้งหมดแล้ว sign in: tombstone ต้องไม่ถูกนับใน claim prompt

### เตรียมข้อมูล

1. ต้องมี Auth config จริงและ network
2. Sign out ให้เป็น Guest
3. สร้าง Project `T1-S5 Deleted Project`
4. สร้าง Task/Event ใน Project นั้น และ Subscription `T1-S5 Deleted Sub`
5. ลบ Task/Event/Subscription
6. ลบ Project
7. ตรวจ Space/Time/Sub ว่าไม่มี active Guest row ของชุดนี้เหลือ
8. อย่าสร้าง Guest data อื่นเพิ่ม

### ขั้นตอนบน Android

1. Settings > บัญชี
2. กดเข้าสู่ระบบด้วย Google
3. เลือก account A
4. รอ sign-in จบ
5. สังเกตว่าจะมี claim prompt หรือไม่

### Expected

- tombstones ที่สร้างจากรายการที่ลบต้องไม่ถูกนับเป็น Guest data สำหรับ claim
- ถ้าไม่มี active Guest row อื่นจริง ต้อง **ไม่** ถาม `เชื่อมข้อมูล Guest กับบัญชีนี้ไหม?`
- User A dataset เปิดตาม flow ปกติ

### PASS / FAIL

**ผล Smoke 5:** [x] PASS

**PASS:** ไม่มี claim prompt ที่เกิดจาก deleted Guest rows  
**FAIL:** prompt โผล่เพราะนับ tombstones หรือจำนวน claim รวมรายการที่ลบแล้ว

---

## Smoke 6 — Claim active Guest data หลังมี tombstones: claim เฉพาะของที่ยังไม่ลบ

### เตรียมข้อมูล

ใช้ clean Guest dataset หรือจดข้อมูลให้ชัด:

1. สร้าง Project `T1-S6 Active Project`
2. สร้าง Task `T1-S6 Active Task` ใต้ Project
3. สร้าง Subscription `T1-S6 Active Sub`
4. สร้าง Task `T1-S6 Deleted Task` แล้วลบ
5. สร้าง Subscription `T1-S6 Deleted Sub` แล้วลบ
6. ตรวจว่า UI เห็นเฉพาะ active rows

### ขั้นตอนบน Android

1. Sign in account A
2. รอ claim prompt
3. ตรวจจำนวนรายการที่ prompt แสดงเทียบกับ **active Guest rows เท่านั้น**
4. กด `เชื่อมข้อมูล Guest`
5. ตรวจ Space/Sub ใน User A
6. Sign out กลับ Guest
7. ตรวจ Guest dataset
8. Sign in A กลับอีกครั้ง

### Expected

- claim count ไม่นับ Deleted Task/Deleted Sub
- A ได้เฉพาะ active Guest rows
- active Task ยังสัมพันธ์กับ Active Project
- deleted rows ไม่โผล่ใน A หลัง claim และไม่โผล่ใน Guest หลัง sign-out
- sign in A รอบถัดไปไม่มี duplicate

### PASS / FAIL

**ผล Smoke 6:** [x] PASS

**PASS:** claim surface/count และข้อมูลหลัง claim สะท้อนเฉพาะ active rows  
**FAIL:** tombstone ถูกนับ/แสดง/claim, relation เสีย หรือเกิด duplicate

---

## Smoke 7 — User A / Guest / User B isolation หลัง soft delete

นี่เป็น regression guard ของ Auth isolation ที่ Ticket กำหนดให้ยังผ่าน

### เตรียมข้อมูล

1. Sign in User A และสร้าง Project `T1-S7 A Private` + Task `T1-S7 A Task`
2. ลบ Task ของ A หนึ่งรายการถ้าต้องการเพิ่ม tombstone control
3. Sign out เป็น Guest
4. สร้าง Project `T1-S7 Guest Private`
5. Sign in User B; ถ้ามี claim prompt ให้เลือก `ใช้บัญชีโดยไม่เชื่อมข้อมูล`
6. สร้าง Project `T1-S7 B Private`

### ขั้นตอนบน Android

1. ขณะเป็น B ตรวจ Space/Time/Sub ว่าไม่เห็น A หรือ Guest
2. Sign out เป็น Guest ตรวจว่าเห็น Guest แต่ไม่เห็น A/B
3. Sign in A ตรวจว่าเห็น A แต่ไม่เห็น Guest/B
4. ลบ `T1-S7 A Private`
5. Sign out แล้วสลับ B/Guest/A อีกรอบ

### Expected

- dataset แยกตาม active identity ทุกครั้ง
- soft delete ของ A ไม่ทำให้ row ของ Guest/B หายหรือโผล่
- tombstone ของ A ไม่หลุดไปแสดงเมื่อสลับ identity

### PASS / FAIL

**ผล Smoke 7:** [x] PASS

**PASS:** ไม่มี cross-account leakage ทั้งก่อนและหลัง delete  
**FAIL:** เห็นข้อมูลของ identity อื่น, delete ข้าม owner, หรือ tombstone ข้าม owner โผล่ใน UI

---

## Smoke 8 — Regression จาก code review: cross-owner Project reference

Code review พบ defect จริงว่า Task/Event read join เคยตรวจ Project id + tombstone แต่ไม่ตรวจ Project owner. โค้ดถูกแก้ให้ joined Project ต้องเป็น owner เดียวกับ active child ด้วย

### ทำไมไม่บังคับทดสอบบน production Android

UI/repository ปกติ **ไม่อนุญาต** ให้สร้าง Task/Event ที่อ้าง Project ของคนละ owner อยู่แล้ว การสร้าง state นี้บนเครื่องจริงต้องแก้ SQLite โดยตรง, bypass repository หรือใช้ debug-only injection ซึ่งเสี่ยงทำฐานข้อมูล QA เสียและไม่ใช่ user flow

ดังนั้น **ไม่ต้องทำ fault injection บน production/tester device**.

### Automated proof ที่ใช้แทน

`test/core/database/soft_delete_sync_pending_test.dart` มี regression:
`cross-owner Project references are exposed as Inbox, not as visible links`

test สร้าง malformed cross-owner Task/Event โดยตรงใน Drift แล้วพิสูจน์ว่า read path ไม่ expose Project ของ owner อื่น แต่แสดง child เป็น Inbox. Targeted suite และ full suite ผ่านหลังแก้ finding นี้

**ผล Smoke 8:** [x] N/A manual — automated-only regression PASS

---

## Scenario ที่ automated test เป็นหลักและไม่ควรบังคับผ่าน production device

### A. ตรวจ physical tombstone / sync_pending / updated_at ใน SQLite

UI ตั้งใจซ่อน implementation detail เหล่านี้ ผู้ใช้ไม่ควรเห็น `deleted_at` หรือ `sync_pending`. การเปิด/แก้ app DB ของ production device ไม่จำเป็นสำหรับ smoke.

พิสูจน์ด้วย `test/core/database/soft_delete_sync_pending_test.dart`: local create/update/delete, Project cascade-to-Inbox และ Guest claim ตรวจ row จริงใน SQLite.

### B. Migration v6 → v7 และ pull cursor

ไม่ควรสร้าง/แก้ historical SQLite file สดบน production device เพื่อบังคับ schema state. `test/core/database/app_database_migration_test.dart` พิสูจน์ migration, data survival, `deleted_at=null`, User pending=true, Guest pending=false และ composite per-user/per-table cursor.

### C. Atomic rollback/fault injection

ไม่ควรทำให้ SQLite transaction ล้มโดยเจตนาบนเครื่อง production. Transaction semantics และ failure behavior ให้ automated real-SQLite tests เป็นหลัก.

### D. Cross-owner malformed foreign relation

ตาม Smoke 8 ให้ automated regression สร้าง malformed state แทนการ corrupt DB บนเครื่อง.

---

# เกณฑ์ผ่าน Ticket 01 manual smoke

ถือว่า manual smoke ผ่านเมื่อ:

- [x] Smoke 1 Guest soft delete ผ่าน
- [x] Smoke 2 Project delete → children Inbox ผ่าน
- [x] Smoke 3 tombstone ไม่หลุดผ่าน picker/detail/form
- [x] Smoke 4 delete + subsequent writes + restart ไม่ resurrect
- [x] Smoke 5 deleted-only Guest dataset ไม่ทำให้ claim prompt โผล่
- [x] Smoke 6 claim ไม่นับ/ไม่ย้าย tombstones และ active relations ยังถูกต้อง
- [x] Smoke 7 User A / Guest / User B isolation ผ่าน
- [x] Smoke 8 manual N/A — automated-only cross-owner regression PASS
- [x] ไม่มี crash หรือข้อมูล active สูญหายระหว่าง flow
- [x] ไม่มี tombstoned row กลับมาให้ผู้ใช้เห็นหลัง navigation/restart

ถ้าข้อใด FAIL ให้หยุด scenario นั้นและจด: identity, ข้อมูลเตรียม, step ล่าสุด, expected, actual, screenshot และ Logcat ที่เกี่ยวข้องก่อนแก้โค้ด

---

# บันทึกผลทดสอบ

| รายการ | ค่า |
|---|---|
| วันที่ทดสอบ | 2026-09-29 |
| Branch / commit หรือ working tree | Ticket 01 working tree ก่อน commit |
| Flutter ผ่าน FVM | |
| Device / model | |
| Android version | |
| App build/version | |
| Google account A | |
| Google account B | |
| Smoke 1 | [x] PASS |
| Smoke 2 | [x] PASS |
| Smoke 3 | [x] PASS |
| Smoke 4 | [x] PASS |
| Smoke 5 | [x] PASS |
| Smoke 6 | [x] PASS |
| Smoke 7 | [x] PASS |
| Smoke 8 | [x] N/A manual — automated-only regression PASS |
| Screenshot / Logcat / หมายเหตุ | Manual Android smoke 1–7 ผ่านทั้งหมดตามการยืนยันของผู้ทดสอบ; Smoke 8 เป็น manual N/A และใช้ automated regression ที่ผ่านแล้ว |
