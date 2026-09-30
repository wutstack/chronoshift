# Ticket 06 — Android manual smoke: sync สองเครื่อง

Ticket: `06-sync-two-device-android-smoke.md`

## 1. เป้าหมาย

พิสูจน์บน Android สอง installation กับ Supabase project จริงว่า sync converge ถูกต้องในกรณีที่ automated tests อย่างเดียวไม่แทนพฤติกรรมบนอุปกรณ์จริงได้ โดย **ไม่รันซ้ำ scenario ที่ Ticket 03/04/05 manual smoke พิสูจน์ผ่านแล้ว**.

Ticket 06 เป็น final acceptance ของ Sync บนสองเครื่อง จึง reuse evidence เดิมได้เมื่อ scenario เดิมมี precondition/ผลลัพธ์เดียวกันและผ่านบน real Android + real Supabase แล้ว ส่วน exact conflict และ offline-write recovery ที่ยังไม่เคยทำแบบ manual end-to-end จะทดสอบเพิ่มในเอกสารนี้.

## 2. เหตุผลที่ปรับ scope การทดสอบ

เดิม Ticket 06 ระบุ checklist 9 กลุ่ม แต่หลัง Ticket 03/04/05 ปิดครบ มี manual evidence ที่ทับซ้อนอยู่แล้ว การรันใหม่ทั้งหมดจะไม่เพิ่มหลักฐานเชิงพฤติกรรมและเพิ่มโอกาสสร้าง test data ซ้ำโดยไม่จำเป็น

### Evidence ที่ reuse โดยไม่ต้องทำซ้ำ

| Requirement เดิมของ Ticket 06 | หลักฐานเดิม | สถานะ |
| --- | --- | --- |
| migration Ticket 02 ถูกใช้กับ Supabase จริง | Ticket 03/04 real Supabase smoke ผ่าน | Covered |
| A สร้าง Project/Task/Event/Subscription → B เห็น | Ticket 04 Scenario 1 และ Ticket 05 Scenario 5 | Covered |
| ลบ Project → Task/Event ไป Inbox บน B | Ticket 04 Scenario 3 | Covered |
| Guest claim แล้วข้อมูลขึ้น cloud | Ticket 04 Scenario 5 | Covered |
| Guest ไม่ claim → ไม่ขึ้น User cloud | Ticket 03 Scenario 6 และ Ticket 05 Scenario 2/7 | Covered |
| clean install/new device login → cloud data ลงครบ | Ticket 04 Scenario 1 ใช้ Clear storage ของ B แล้ว sign-in/pull | Covered |
| sync status success / failure / retry / Guest | Ticket 03 Scenario 7 + Ticket 04 Scenario 6 | Covered |
| User A/B local isolation และ manual sync ระดับ Project | Ticket 03 Scenario 8 + Auth Ticket 05 multi-user smoke | Covered บางส่วน; Ticket 06 เพิ่ม all-table cloud isolation ด้านล่าง |

### Manual gap ที่ยังต้องพิสูจน์ใน Ticket 06

1. edit/edit conflict บน Android สองเครื่องจริง — write ที่เกิดทีหลังต้องชนะและทั้งสองเครื่อง converge
2. delete/edit conflict — delete เกิดก่อน แล้ว edit อีกเครื่องเกิดทีหลัง ต้อง resurrect row และ converge
3. offline เขียนหลาย table แล้ว network กลับ + resume — ต้อง auto-sync ขึ้น cloud โดยไม่กด manual sync บนเครื่องต้นทาง
4. User B บน shared device — sync all tables แล้ว clean installation ของ B ต้องไม่เห็น/ได้รับ rows ของ User A และกลับกัน

Exact timestamp/race injection ที่ต้องควบคุมระดับ transport ยังคงใช้ automated tests เป็นหลักฐาน deterministic; manual smoke นี้ทดสอบเฉพาะ state ที่สร้างได้ผ่าน production UI อย่างปลอดภัย.

## 3. Prerequisites

ต้องมี:

- Android สอง installation เรียก **Device A** และ **Device B**; อย่างน้อย A เป็นเครื่องจริง
- build เดียวกันทั้งสองฝั่ง
- Supabase project จริงที่ Ticket 03/04 smoke ใช้ผ่านแล้ว
- Google test account **User A** และ **User B** คนละบัญชี
- ทั้งสองบัญชี sign-in ผ่าน Google/Supabase ได้
- network ของ A/B เปิด/ปิดแยกกันได้
- Android date/time ของทั้งสองเครื่องตั้งเป็น automatic เพื่อไม่สร้าง client `updated_at` ที่เพี้ยนจากการตั้งเวลาเอง

ก่อนแต่ละ scenario ให้แน่ใจว่า identity ถูกต้อง และใช้ marker ตามเอกสารนี้ตรงตัวเพื่อแยกจากข้อมูลเก่า.

## 4. Marker

### Edit/Edit

- Project: `T06-EE-P`
- Task baseline: `T06-EE-T`
- A older edit: `T06-EE-A-OLDER`
- B newer edit: `T06-EE-B-NEWER`

### Delete/Edit

- Project: `T06-DE-P`
- Task baseline: `T06-DE-T`
- later edit: `T06-DE-RESURRECTED`

### Offline writes

- Project: `T06-OFF-P`
- Task: `T06-OFF-T`
- Event: `T06-OFF-E`
- Subscription: `T06-OFF-S`

### Multi-user cloud isolation

User A:
- `T06-UA-P`
- `T06-UA-T`
- `T06-UA-E`
- `T06-UA-S`

User B:
- `T06-UB-P`
- `T06-UB-T`
- `T06-UB-E`
- `T06-UB-S`

---

## 5. Scenario 1 — edit/edit conflict: write ที่เกิดทีหลังต้องชนะ

### Requirement

แก้ Task เดียวกันสองเครื่อง แล้ว edit ที่เกิดทีหลังต้องชนะทั้งสองเครื่องตาม LWW.

### เตรียม baseline

Device A:

1. เปิด network และ sign in เป็น User A
2. สร้าง Project `T06-EE-P`
3. สร้าง Task `T06-EE-T` และผูกกับ `T06-EE-P`
4. Settings → Account → `ซิงก์ตอนนี้`
5. รอจน sync สำเร็จ

Device B:

1. เปิด network และ sign in User A บัญชีเดียวกับ A
2. Settings → Account → `ซิงก์ตอนนี้`
3. รอสำเร็จ
4. ตรวจว่าเห็น `T06-EE-P` และ `T06-EE-T`
5. เปิด Task และยืนยันว่า Project ยังเป็น `T06-EE-P`

### ขั้นตอน conflict

1. ปิด internet ของ **Device B เท่านั้น**
2. Device A เปิด `T06-EE-T`
3. เปลี่ยนชื่อเป็น `T06-EE-A-OLDER`
4. Save
5. A → Settings → Account → `ซิงก์ตอนนี้`
6. รอ sync สำเร็จ
7. รอเพิ่มประมาณ 5 วินาที
8. Device B ซึ่งยัง offline เปิด Task baseline ที่ยังมี local copy
9. เปลี่ยนชื่อเป็น `T06-EE-B-NEWER`
10. Save
11. ตรวจว่า B แสดงชื่อใหม่
12. เปิด internet ของ B
13. B → Settings → Account → `ซิงก์ตอนนี้`
14. รอ sync สำเร็จ
15. A → Settings → Account → `ซิงก์ตอนนี้`
16. รอสำเร็จ
17. ตรวจ Task บน A และ B

### Expected

- A และ B ลงท้ายเป็น `T06-EE-B-NEWER`
- Task ยังผูก `T06-EE-P`
- ไม่มี duplicate
- หลัง sync จบทั้งสองเครื่องเห็น state เดียวกัน

**PASS:** newer edit ของ B ชนะและ A/B converge
**FAIL:** older edit ของ A กลับมาชนะ, A/B คนละค่า, duplicate หรือ relation หาย

- [x] Scenario 1 PASS

---

## 6. Scenario 2 — delete ก่อน แล้ว edit ทีหลังต้องชนะ

### Requirement

ลบบนเครื่องหนึ่ง แล้วอีกเครื่องแก้ row เดียวกันทีหลัง — operation ที่ใหม่กว่าต้องชนะตาม LWW.

### เตรียม baseline

Device A:

1. online และ User A active
2. สร้าง Project `T06-DE-P`
3. สร้าง Task `T06-DE-T` ผูกกับ Project
4. `ซิงก์ตอนนี้` และรอสำเร็จ

Device B:

1. User A active
2. `ซิงก์ตอนนี้`
3. ตรวจว่าเห็น `T06-DE-T`

### ขั้นตอน conflict

1. ปิด internet ของ **B เท่านั้น**
2. A ลบ Task `T06-DE-T`
3. ยืนยัน Delete
4. A → `ซิงก์ตอนนี้`
5. รอสำเร็จ
6. รอเพิ่มประมาณ 5 วินาที
7. B ยัง offline เปิด local `T06-DE-T`
8. เปลี่ยนชื่อเป็น `T06-DE-RESURRECTED`
9. Save
10. เปิด network ของ B
11. B → `ซิงก์ตอนนี้`
12. รอสำเร็จ
13. A → `ซิงก์ตอนนี้`
14. รอสำเร็จ
15. ตรวจ A/B

### Expected

- ทั้ง A/B เห็น `T06-DE-RESURRECTED`
- Task ไม่อยู่ในสถานะ deleted แล้ว
- Task ยังผูก `T06-DE-P`
- ไม่มี duplicate

**PASS:** edit ที่เกิดหลัง tombstone resurrect row และทุกเครื่อง converge
**FAIL:** Task ยังหาย, tombstone เก่าชนะ, A/B คนละ state หรือเกิด duplicate

> ทิศกลับ edit ก่อน → delete ทีหลังไม่ต้อง manual ซ้ำ เพราะ exact edit/delete ordering ทั้งสองทิศมี automated two-device tests ใน Ticket 03/04 แล้ว

- [x] Scenario 2 PASS

> **Regression found and verified 2026-09-30:** หลัง Scenario 2 เดิมผ่าน เคยพบ ghost child ใน Inbox เมื่อ A ลบทั้ง Project + resurrected child แล้ว B sync. Root cause คือ Project reconciliation เกิดก่อน child tombstone pull. แก้ใน `ProjectSyncService` พร้อม regression `pulling Project and child tombstones does not leave ghost Inbox rows`; test proven to bite กับ implementation เดิม, automated suite ผ่าน และ Android rerun ของ Scenario 2 + cleanup regression ผ่านแล้ว. ดู `docs/troubleshooting/sync-ghost-inbox-after-project-child-delete.md`.

### Cleanup regression หลัง Scenario 2 — mandatory rerun

หลัง Scenario 2 converge เป็น `T06-DE-RESURRECTED` แล้ว:

1. บน A ลบ `T06-DE-RESURRECTED` และลบ `T06-DE-P` ให้หมด
2. A → `ซิงก์ตอนนี้` และรอสำเร็จ
3. B → `ซิงก์ตอนนี้` และรอสำเร็จ
4. B ต้องไม่เห็น `T06-DE-P` และต้องไม่เหลือ `T06-DE-RESURRECTED` ใน Inbox หรือที่อื่น
5. เพื่อเช็กว่า sync path ยังปกติ ให้ B สร้าง Task ใหม่ใน Inbox ชื่อ `T06-DE-INBOX-NEW` แล้ว sync
6. A sync/pull แล้วต้องเห็น `T06-DE-INBOX-NEW`

**PASS:** tombstones จาก A ลบ Project+child บน B ได้ครบ และ Task ใหม่ใน Inbox ยัง sync ได้
**FAIL:** child เก่าค้างเป็น ghost Inbox row, tombstone ไม่ apply หรือ Task ใหม่ sync ข้ามเครื่องไม่ได้

- [x] Scenario 2 cleanup regression PASS

---

## 7. Scenario 3 — offline เขียนหลายอย่าง แล้วกลับ online ต้อง auto-sync

### Requirement

ปิดเน็ต แก้หลายอย่าง เปิดเน็ต แล้วข้อมูล pending ต้องขึ้น cloud อัตโนมัติเมื่อมี safe auto-sync trigger โดยไม่ต้องกด manual sync บนเครื่องต้นทาง.

### เตรียม

1. A/B online
2. ทั้งคู่ sign in User A
3. ให้ baseline sync สำเร็จ
4. ปิด internet ของ **A เท่านั้น**
5. B ยัง online

### ขั้นตอนบน A ขณะ offline

1. สร้าง Project `T06-OFF-P`
2. สร้าง Task `T06-OFF-T` ผูกกับ Project
3. สร้าง Event `T06-OFF-E` ผูกกับ Project
4. สร้าง Subscription `T06-OFF-S`
5. ตรวจ Space / Time / Sub ว่าเห็น local data ครบ
6. รออย่างน้อย 5 วินาทีหลัง write สุดท้าย
7. ยืนยันว่า network outage ไม่ทำให้ logout และ local data ไม่หาย

### คืน network และพิสูจน์ auto-sync

1. เปิด network ของ A กลับ
2. **ห้ามกด `ซิงก์ตอนนี้` บน A**
3. กด Home ให้ ChronoShift เข้า background
4. กลับเข้า ChronoShift จาก Recent Apps เพื่อให้เกิด resume trigger
5. รอประมาณ 5–10 วินาที
6. B → Settings → Account → `ซิงก์ตอนนี้` หนึ่งครั้งเพื่อ pull cloud state มาตรวจ
7. ตรวจ Space / Time / Sub บน B

### Expected

B ต้องเห็นครบ:

- `T06-OFF-P`
- `T06-OFF-T`
- `T06-OFF-E`
- `T06-OFF-S`

และ:

- Task/Event relation ยังชี้ `T06-OFF-P`
- ไม่มี duplicate
- A ไม่ถูก logout ตอน offline
- A ไม่ต้องกด manual sync หลัง network กลับ

**PASS:** offline writes ขึ้น cloud หลัง network กลับ + resume auto-sync และ B pull ได้ครบ
**FAIL:** ต้องกด manual sync บน A, บาง table ไม่ขึ้น, relation เสีย, duplicate หรือ offline ทำให้ logout/data loss

> Ticket 05 ไม่ได้เพิ่ม connectivity-listener ที่ sync ทันทีเพียงเพราะ network กลับมา ดังนั้น deterministic manual flow คือ **network กลับ → resume → auto-sync**. การคาดหวังว่า Wi-Fi เปิดแล้ว foreground app ต้อง retry ทันทีโดยไม่มี trigger เป็น requirement ใหม่ ไม่ใช่ Ticket 05 behavior.

- [x] Scenario 3 PASS

---

## 8. Scenario 4 — User B บน shared device ต้องไม่ push User A rows

### Requirement

เมื่อ A และ B เคยใช้เครื่องเดียวกัน sync ต้องอ่าน/เขียนเฉพาะ active User และห้ามส่ง local rows ของ User อื่นขึ้น cloud account ปัจจุบัน.

### Part A — สร้าง User A cloud dataset บน Device A

1. Device A sign in User A
2. สร้าง Project `T06-UA-P`
3. สร้าง Task `T06-UA-T` ผูกกับ Project
4. สร้าง Event `T06-UA-E` ผูกกับ Project
5. สร้าง Subscription `T06-UA-S`
6. Settings → Account → `ซิงก์ตอนนี้`
7. รอสำเร็จ

### Part B — เปลี่ยน Device A เป็น User B และ sync

1. Sign out User A
2. Sign in User B
3. ถ้ามี Guest claim prompt ให้เลือก `ใช้บัญชีโดยไม่เชื่อมข้อมูล`
4. ตรวจว่า User B ไม่เห็น marker ของ User A
5. สร้าง:
   - `T06-UB-P`
   - `T06-UB-T` ผูก `T06-UB-P`
   - `T06-UB-E` ผูก `T06-UB-P`
   - `T06-UB-S`
6. Settings → Account → `ซิงก์ตอนนี้`
7. รอสำเร็จ

ตอนนี้ Device A มี local rows ของทั้ง User A และ User B แต่ active owner เป็น B; sync ของ B ต้องส่งเฉพาะ B.

### Part C — clean Device B แล้วตรวจ cloud ของ User B

1. Device B → Android Settings → Apps → ChronoShift → Storage → Clear storage/data
2. เปิด ChronoShift ใหม่
3. Sign in **User B**
4. รอ auto-sync หรือกด `ซิงก์ตอนนี้`
5. ตรวจ Space / Time / Sub

ต้องเห็น:

- `T06-UB-P`
- `T06-UB-T`
- `T06-UB-E`
- `T06-UB-S`

ต้องไม่เห็น:

- `T06-UA-P`
- `T06-UA-T`
- `T06-UA-E`
- `T06-UA-S`

### Part D — clean Device B แล้วตรวจ cloud ของ User A

1. Clear storage/data ของ Device B อีกครั้ง
2. เปิด app ใหม่
3. Sign in **User A**
4. sync
5. ตรวจ Space / Time / Sub

ต้องเห็น User A markers และต้องไม่เห็น User B markers.

### Expected

- clean pull ของ B มีเฉพาะ B
- clean pull ของ A มีเฉพาะ A
- Task/Event relation ของแต่ละบัญชีถูกต้อง
- ไม่มี row ข้าม owner หรือ duplicate

**PASS:** cloud datasets ของ A/B แยกกันครบทั้ง 4 tables แม้ Device A เคยเก็บ local rows ของทั้งสอง User
**FAIL:** clean installation ของ User หนึ่งเห็น marker ของอีก User, relation ข้าม owner หรือ sync ทำให้ข้อมูลอีก User เปลี่ยน/หาย

- [x] Scenario 4 PASS

---

## 9. Automated-only / Manual N/A

รายการต่อไปนี้ไม่ควร fault-inject บน production Android และมี automated evidence อยู่แล้ว:

- exact timestamp boundary ของ LWW และ older write ที่เดินทางมาถึง server ช้ากว่า
- edit ระหว่าง push ต้องยัง pending
- owner เปลี่ยนกลาง in-flight push
- rejected row / malformed row / wrong-owner forged row
- batch failure fallback ต่อ row
- server cursor overlap / pagination / device clock drift
- exact coalescing count ของ auto-sync trigger

**Manual result:** N/A — ใช้ automated verification ของ Ticket 03/04/05 เป็นหลักฐาน deterministic

## 10. Final PASS gate

Ticket 06 manual verification ผ่านเมื่อ:

- [x] Scenario 1 edit/edit conflict PASS
- [x] Scenario 2 delete/edit conflict PASS
- [x] Scenario 3 offline multi-write → auto-sync PASS
- [x] Scenario 4 multi-user all-table cloud isolation PASS
- [x] reused Ticket 03/04/05 manual evidence ตามตารางข้อ 2 ยังเป็น PASS
- [x] automated-only cases ใช้ผล automated verification ที่ผ่านแล้ว
- [x] ไม่พบ data loss, wrong-owner data, duplicate, stale relation หรือ unexpected logout

## 11. บันทึกผล

วันที่ทดสอบ: **2026-09-30**
Device A / Android: __________
Device B / Android: __________
Build/commit: __________

| Scenario | ผล | หมายเหตุ |
| --- | --- | --- |
| 1 — edit/edit LWW | [x] PASS | |
| 2 — delete/edit LWW | [x] PASS | cleanup regression ghost Inbox ผ่านหลัง fix |
| 3 — offline multi-write auto-sync | [x] PASS | |
| 4 — multi-user cloud isolation | [x] PASS | |

**Manual Android smoke Ticket 06:** [x] PASS
