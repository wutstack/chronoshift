# Ticket 08 — Manual Android Smoke: Import JSON

เอกสารนี้ใช้ตรวจ Ticket 08 บน Android เครื่องจริงหลัง code review และ automated verification ผ่านแล้ว และเป็น **combined Ticket 07 + Ticket 08 Export → Import verification** ตามที่ Ticket 07 ย้าย manual smoke มารวมไว้ที่ Ticket 08

> Source of truth: [08-import-json.md](08-import-json.md), ส่วน Export / Import ใน [spec.md](spec.md), ownership boundary ใน [../spec-auth.md](../../spec-auth.md), และ requirement ฝั่ง Export ที่ย้ายมารวมใน [07-export-json-android-smoke.md](07-export-json-android-smoke.md)

## สถานะการตรวจ

- Automated code review หลังแก้ findings: Standards = 0 actionable findings, Spec = 0 actionable findings
- `fvm flutter analyze`: ผ่าน
- `fvm flutter test --coverage`: 607 passed, 2 skipped, 0 failed
- coverage gate: 93.9% ≥ 80%
- `git diff --check`: ผ่าน
- Manual Android smoke: **PASS — 2026-10-06**
- วันที่ทดสอบบน Android จริง: **2026-10-06**

## สรุปผลการทดสอบ

| รายการ | ผล |
| --- | --- |
| Preparation — Guest A/B export + User A export | PASS |
| Scenario 1 — Import picker cancel + retry | PASS |
| Scenario 2 — Fresh reinstall Guest Export → Import round-trip | PASS |
| Scenario 3 — Merge + LWW + local-only row | PASS |
| Scenario 4 — Guest export → User A import → auto-sync → fresh install pull | PASS |
| Scenario 5 — User A export → Guest import | PASS |
| Scenario 6 — Unsupported/malformed file + no partial changes | PASS |
| Scenario 7 — Orphan Task/Event → Inbox/no-project | PASS |
| Scenario 8.1 — Large text | PASS |
| Scenario 8.2 — TalkBack / semantics | PASS |
| Combined Ticket 07 + 08 manual Android smoke | **PASS** |
| Fault-injection scenarios in §15 | **Manual N/A — automated-only evidence used** |

---

# 1. สิ่งที่ smoke นี้ต้องพิสูจน์

Manual smoke รอบนี้ต้องพิสูจน์สิ่งที่ automated test อย่างเดียวพิสูจน์ Android integration จริงไม่ได้:

1. Android save picker ของ Export เปิดและเขียนไฟล์จริงได้
2. Android open/file picker ของ Import เปิดและอ่านไฟล์จริงได้
3. ไฟล์ที่ Export จากแอปเอง Import กลับได้หลัง clear/reinstall จริง
4. regression จาก code review เรื่อง timestamp parser ไม่กลับมา — ไฟล์ Export จริงที่มี `exportedAt/created_at/updated_at/deleted_at` ต้อง Import ได้
5. Import เป็น merge ไม่ใช่ replace และ LWW บน `updated_at` ทำงานกับไฟล์ A/B จริง
6. Guest export → User import และ User export → Guest import re-stamp owner เป็น active identity จริง
7. User import ทำให้แถวที่เปลี่ยน sync ต่อขึ้น cloud และ fresh install ดึงกลับมาได้
8. invalid/unsupported file แสดง error ที่เข้าใจได้และไม่ทิ้ง partial visible data
9. Task/Event ที่อ้าง Project ที่ไม่มีอยู่จริงถูกนำเข้าเป็นกล่องเข้า
10. Cancel Android picker เป็น no-op และ retry ได้
11. Import control ใช้งานได้ที่ large system text และ semantics บน Android จริง
12. ฝั่ง Export ที่ Ticket 07 ฝากมารวม: active-owner isolation, top-level schema, forbidden fields, cancel และ large text

---

# 2. Prerequisites / config

## 2.1 Workspace / build

รันจาก workspace `chronoshifts` และใช้ Flutter ผ่าน FVM เท่านั้น

ตรวจอุปกรณ์:

```powershell
fvm flutter devices
```

build ที่ใช้ทดสอบ User/Auth/Sync ต้องมีค่าจริงเหมือน auth/sync smoke เดิม:

- `SUPABASE_URL`
- `SUPABASE_PUBLISHABLE_KEY` หรือ publishable/anon key ที่ environment นี้ใช้อยู่
- `GOOGLE_WEB_CLIENT_ID` — Google OAuth **Web client ID** ที่ Supabase Google provider ใช้
- Android OAuth client ต้องตรง package `com.chronoshift.chronoshifts` และ SHA ของ signing key ที่ใช้รัน build นี้

ตัวอย่าง:

```powershell
fvm flutter run -d <DEVICE_ID> `
  --dart-define=SUPABASE_URL=<YOUR_SUPABASE_URL> `
  --dart-define=SUPABASE_PUBLISHABLE_KEY=<YOUR_PUBLISHABLE_KEY> `
  --dart-define=GOOGLE_WEB_CLIENT_ID=<YOUR_WEB_CLIENT_ID>
```

ถ้าใช้ tester APK/Firebase App Distribution ที่ embed config แล้ว ไม่ต้องส่ง dart-define ซ้ำ

**ห้าม** ใส่ Google Web Client Secret, access token, refresh token หรือ service-role key ลง Flutter command, screenshot, log หรือเอกสารผล smoke

## 2.2 Android / account / file tools

ต้องมี:

- Android จริงอย่างน้อย 1 เครื่อง
- Google test account A ที่ sign in ChronoShift ผ่าน Supabase ได้จริง
- อินเทอร์เน็ตสำหรับ scenario User/Auth/Sync
- Android Files / Files by Google หรือ file manager ที่เข้า `Downloads` / `Documents` ได้
- text/JSON viewer เพื่อเปิดไฟล์ JSON จาก Android
- พื้นที่ว่างพอสำหรับไฟล์ smoke หลายไฟล์
- ถ้า OAuth app อยู่สถานะ Testing ให้ Account A อยู่ใน Google OAuth Test users

## 2.3 Folder ที่ใช้เก็บไฟล์

สร้าง shared folder เช่น:

`Downloads/ChronoShift-T8-Smoke/`

ไฟล์ใน folder นี้ต้องอยู่นอก app-private storage เพื่อให้ยังอยู่หลัง clear storage / uninstall

ก่อน uninstall ทุกครั้ง ให้เปิด Files แล้วยืนยันว่าไฟล์ fixture/export ที่ต้องใช้ยังอยู่ใน shared folder

## 2.4 บันทึกข้อมูลรอบทดสอบ

จดก่อนเริ่ม:

- Device model:
- Android version:
- Build/source HEAD:
- วันที่/เวลา: 2026-10-06
- Account A:
- วิธีติดตั้ง build: `fvm flutter run` / tester APK / Firebase App Distribution
- Folder เก็บ smoke files:

ห้ามจด secret/token

---

# 3. Marker ที่ใช้

ใช้ prefix ที่ไม่ชนข้อมูลเก่า เช่นวันที่รันจริง แทน `<RUN>`

ตัวอย่าง `<RUN> = 20261003`

## Guest source dataset

สร้างให้มี **5 rows** ใน export:

- Project: `T8 <RUN> G PROJECT`
- Task สำหรับ LWW: `T8 <RUN> G TASK V1`
- Task ที่จะลบ: `T8 <RUN> G DELETED TASK`
- Event: `T8 <RUN> G EVENT`
- Subscription: `T8 <RUN> G SUB`

## User A dataset

- Project: `T8 <RUN> U PROJECT`
- Task: `T8 <RUN> U TASK`
- Event: `T8 <RUN> U EVENT`
- Subscription: `T8 <RUN> U SUB`

## Local-only merge marker

- Project หรือ Task: `T8 <RUN> LOCAL EXTRA`

ใช้ marker เหล่านี้ตรง ๆ เพื่อค้นใน UI และ JSON ง่าย

---

# 4. เตรียมไฟล์หลัก A / B / User ก่อน scenario reset

ส่วนนี้ทำครั้งเดียวก่อน fresh-install scenarios

## 4.1 เริ่มจาก Guest ที่สะอาด

1. Android → App info → ChronoShifts → Storage → **Clear storage / Clear data**
2. เปิด ChronoShifts
3. รอ Splash แล้วต้องเข้า Space โดยไม่บังคับ Login
4. เปิด Settings และยืนยันว่าเป็น Guest
5. ตรวจว่า marker `T8 <RUN>` จากรอบเก่าไม่มีใน UI

## 4.2 สร้าง Guest dataset V1

สร้างข้อมูล:

1. Project `T8 <RUN> G PROJECT`
   - ตั้งสี
   - ใส่ start/end date ถ้าฟอร์มเปิดให้ใส่
2. Task `T8 <RUN> G TASK V1`
   - ผูก Project ด้านบน
   - ใส่ detail/note/date range เพื่อให้ round-trip มีหลาย field
3. Task `T8 <RUN> G DELETED TASK`
   - ผูก Project เดียวกัน
4. Event `T8 <RUN> G EVENT`
   - ผูก Project
   - เลือกวัน/เวลา
   - ใช้ online หรือ onsite แบบใดแบบหนึ่งและกรอก field ที่เกี่ยวข้อง
5. Subscription `T8 <RUN> G SUB`
   - ตั้ง category, billing cycle, price, next billing date และ field ที่ UI เปิดให้กรอก
6. ลบ `T8 <RUN> G DELETED TASK`
7. ยืนยันว่า Task ที่ลบหายจาก UI ปกติ แต่ marker Guest อื่นยังอยู่

## 4.3 Export picker Cancel + retry แล้วสร้างไฟล์ A

1. Settings → **ส่งออกข้อมูล**
2. Android save picker ต้องเปิด
3. กด Back / Cancel โดยไม่ Save
4. กลับ Settings แล้วตรวจว่า:
   - ไม่มีข้อความ **ส่งออกข้อมูลแล้ว**
   - ไม่มีข้อความ **ส่งออกข้อมูลไม่สำเร็จ กรุณาลองใหม่**
   - ไม่มีไฟล์ใหม่เกิดจากรอบ cancel
   - ปุ่มส่งออกข้อมูลยังกดซ้ำได้
5. กด **ส่งออกข้อมูล** อีกครั้ง
6. Android save picker ต้องเปิดซ้ำได้
7. Save เป็น `t8-<RUN>-guest-A.json` ใน shared folder
8. กลับแอป ต้องเห็น **ส่งออกข้อมูลแล้ว**
9. เปิดไฟล์จาก Files/JSON viewer

ตรวจด้วยตา:

- `"format": "chronoshifts-export"`
- `"version": 1`
- มี `"exportedAt"`
- มี arrays `projects/tasks/events/subscriptions`
- พบ Project, Task V1, Event, Subscription
- พบ `G DELETED TASK` ใน JSON แม้ไม่อยู่ใน UI
- deleted task มี `deleted_at` ไม่ใช่ null
- ไม่มี `user_id`
- ไม่มี `sync_pending`
- ไม่มี `server_updated_at`

ถ้าไฟล์เปิดไม่ได้หรือ JSON เสีย ให้หยุด: Scenario Export ฝั่ง Ticket 07 FAIL

## 4.4 สร้าง Guest V2 และ Export ไฟล์ B

แก้ **เฉพาะ Task LWW**:

1. เปิด `T8 <RUN> G TASK V1`
2. เปลี่ยนชื่อเป็น `T8 <RUN> G TASK V2`
3. บันทึก
4. อย่าแก้ Project/Event/Subscription อื่น
5. Settings → ส่งออกข้อมูล
6. Save เป็น `t8-<RUN>-guest-B.json`
7. เปิดไฟล์และยืนยันว่ามี `G TASK V2` และไม่มีชื่อ V1 ใน row เดิม

> ไฟล์ A กับ B ต้องมาจาก row id เดิม แต่ B มี `updated_at` ของ Task ใหม่กว่า A จุดนี้ใช้พิสูจน์ LWW โดยไม่ต้องแก้ SQLite หรือ forge id

## 4.5 เตรียม User A export สำหรับ User → Guest

1. ขณะ Guest dataset ยังอยู่ เปิด Settings → Account
2. Sign in ด้วย Account A
3. ถ้ามี prompt เชื่อม Guest data ให้เลือก **ใช้บัญชีโดยไม่เชื่อม / ไม่ claim**
4. หลัง User A active ยืนยันว่า Guest markers ไม่แสดงใน Lens
5. สร้าง User markers ทั้ง 4 ชนิดตามข้อ 3
6. รอ sync ปกติให้จบหรือดูว่า Settings แสดง sync สำเร็จ
7. Settings → **ส่งออกข้อมูล**
8. Save เป็น `t8-<RUN>-user-A.json`
9. เปิดไฟล์และค้น:
   - ต้องพบ User A markers
   - ต้อง **ไม่พบ** Guest markers
   - ไม่มี `user_id`, `sync_pending`, `server_updated_at`
10. Sign out แล้วกลับ Guest
11. ยืนยัน Guest markers กลับมา และ User A markers ไม่แสดง
12. เปิด Settings → **ส่งออกข้อมูล**
13. Save เป็น `t8-<RUN>-guest-after-logout.json`
14. เปิดไฟล์จาก Files/JSON viewer
15. ตรวจว่า:
    - พบ Guest markers รอบนี้
    - ไม่พบ User A markers รอบนี้
    - ไม่มี `user_id`, `sync_pending`, `server_updated_at`

จุดนี้พิสูจน์ regression ฝั่ง Ticket 07 ว่า Auth/ActiveOwner เปลี่ยน User → Guest แล้ว Export ใช้ owner ใหม่ทันที ไม่ cache owner เก่า

> Account A อาจมีข้อมูล cloud เก่าจาก smoke ก่อนหน้าได้ ไม่ต้องลบข้อมูลเก่า ขอเพียง unique markers รอบนี้ค้นเจอและ Guest markers ไม่หลุดเข้า User export

**ผล Preparation:** [x] PASS / [ ] FAIL

---

# 5. Scenario 1 — Android Import picker Cancel = no-op และ retry ได้

## เตรียมก่อน scenario

- อยู่ Guest
- Guest markers จาก preparation ยังอยู่
- จดชื่อ/จำนวน marker ที่เห็นก่อนกด Import

## ขั้นตอนบน Android

1. เปิด Settings
2. กด **นำเข้าข้อมูล**
3. Android file picker ต้องเปิดจริง
4. กด Back / Cancel โดยไม่เลือกไฟล์
5. กลับ Settings
6. ตรวจ Lens เดิม
7. กลับ Settings แล้วกด **นำเข้าข้อมูล** อีกครั้ง
8. รอบ retry เลือกไฟล์ A หรือ B จริง

## Expected

หลัง Cancel:

- ไม่มีข้อความ success ใหม่
- ไม่มีข้อความ error ใหม่
- data ก่อนกด Import ไม่เปลี่ยน
- Settings ยังใช้งานได้
- ปุ่มนำเข้าข้อมูลยังกดซ้ำได้
- app ไม่ crash/hang

หลัง retry:

- file picker เปิดซ้ำได้
- เลือกไฟล์ได้จริง
- import flow ทำงานต่อได้

## PASS / FAIL

**PASS** เมื่อ cancel ไม่มี side effect และ retry ไม่ต้อง restart app

**FAIL** ถ้า cancel เปลี่ยนข้อมูล, แสดง success/error หลอก, control ค้าง disabled, picker กลับมาเปิดไม่ได้ หรือ app crash

**ผล Scenario 1:** [x] PASS / [ ] FAIL

---

# 6. Scenario 2 — Fresh reinstall: Export จริง → Import จริงแบบ Guest round-trip

นี่คือ regression สำคัญจาก code review เรื่อง timestamp parser: ไฟล์ที่แอป Export เองต้อง Import กลับได้จริง

## เตรียมก่อน scenario

1. ยืนยันว่าไฟล์ `t8-<RUN>-guest-A.json` อยู่ใน shared folder และเปิดจาก Files ได้
2. ถอนการติดตั้ง ChronoShifts จาก Android
3. ตรวจใน Files ว่าไฟล์ A ยังอยู่
4. ติดตั้ง build เดิมอีกครั้ง
   - เช่นรัน `fvm flutter run -d <DEVICE_ID> ...dart-defines...`
5. เปิดแอปโดย **ยังไม่ sign in**
6. ต้องเข้า Guest ที่ว่าง — marker `T8 <RUN>` ยังไม่แสดง
7. สำหรับการพิสูจน์ว่า Guest import ไม่พึ่ง cloud สามารถปิด Wi-Fi/mobile data ก่อน Import ได้

## ขั้นตอนบน Android

1. เปิด Settings
2. กด **นำเข้าข้อมูล**
3. เลือก `t8-<RUN>-guest-A.json`
4. กลับแอป
5. อ่าน summary
6. กลับ Space / Time / Sub และตรวจ marker

## Expected

- file picker เปิดจริงและเลือกไฟล์จาก shared storage ได้
- ต้องไม่เห็น error `นำเข้าข้อมูลไม่สำเร็จ ไฟล์ไม่ถูกต้องหรือไม่รองรับ`
- summary ควรเป็น:
  - **เพิ่ม 5**
  - **แก้ไข 0**
  - **ข้าม 0**
- UI ต้องพบ:
  - `G PROJECT`
  - `G TASK V1`
  - `G EVENT`
  - `G SUB`
- `G DELETED TASK` ต้อง **ไม่กลับมาแสดง** ใน UI ปกติ เพราะ tombstone ถูก import มาด้วย
- Task/Event ยังผูก Project ถูกต้อง
- field ที่แก้ไว้ก่อน export เช่น date/detail/note/time/price ต้องกลับมาถูกต้อง
- app ไม่ crash/hang

ถ้าปิด network:

- Guest import ต้องยังสำเร็จ
- network offline ต้องไม่เปลี่ยนผล local import

## PASS / FAIL

**PASS** เมื่อ fresh install ที่ไม่มี local DB เดิม import ไฟล์ Export จริงได้ครบตามด้านบน

**FAIL** ทันทีถ้า valid app-generated file ถูก reject โดยเฉพาะ error เกี่ยวกับ format/timestamp, row ขาด, deleted row ฟื้นผิด, relation หาย หรือ import ต้องพึ่ง network

**ผล Scenario 2:** [x] PASS / [ ] FAIL

---

# 7. Scenario 3 — Merge + LWW: file ใหม่กว่าชนะ, local ใหม่กว่าชนะ, local-only row ไม่หาย

ใช้ A/B เพื่อพิสูจน์ merge โดยไม่แก้ไฟล์หรือฐานข้อมูลด้วยมือ

## เตรียมก่อน scenario

เริ่มจาก state หลัง Scenario 2:

- local Guest มีข้อมูลจาก **A**
- Task ชื่อ `G TASK V1`
- มี 5 imported rows รวม tombstone
- สร้างข้อมูลใหม่บนเครื่องที่ไม่มีใน A/B เช่น Project หรือ Task `T8 <RUN> LOCAL EXTRA`

## 7.1 Import B — ไฟล์ใหม่กว่าต้อง update เฉพาะ Task

1. Settings → นำเข้าข้อมูล
2. เลือก `t8-<RUN>-guest-B.json`
3. อ่าน summary
4. เปิด Task LWW
5. ตรวจ `LOCAL EXTRA`

### Expected

เพราะ B ต่างจาก A เฉพาะ Task LWW:

- summary ควรเป็น **เพิ่ม 0 · แก้ไข 1 · ข้าม 4**
- Task เปลี่ยนจาก `G TASK V1` → `G TASK V2`
- Project/Event/Subscription เดิมยังอยู่
- deleted task ยังไม่ฟื้น
- `LOCAL EXTRA` ยังอยู่ — Import ต้อง merge ไม่ replace ทั้ง dataset

## 7.2 ทำ local ให้ใหม่กว่า B แล้ว import B ซ้ำ

1. แก้ Task `G TASK V2`
2. เปลี่ยนชื่อเป็น `T8 <RUN> G TASK V3 LOCAL NEWER`
3. บันทึก
4. Settings → นำเข้าข้อมูล
5. เลือกไฟล์ B **ไฟล์เดิม**
6. อ่าน summary
7. เปิด Task อีกครั้ง

### Expected

- Task ต้องยังชื่อ `G TASK V3 LOCAL NEWER`
- B ต้องไม่ย้อนกลับไป V2
- ถ้าไม่มี row อื่นเปลี่ยนหลัง 7.1 summary ควรเป็น **เพิ่ม 0 · แก้ไข 0 · ข้าม 5**
- `LOCAL EXTRA` ยังอยู่

## PASS / FAIL

**PASS** เมื่อ newer file update ได้, older/equal file ไม่ overwrite local newer และ local-only data ไม่ถูกลบ

**FAIL** ถ้า import replace dataset, V3 ถูกย้อนเป็น V2, B ไม่อัปเดต V1 → V2 ทั้งที่ timestamp ใหม่กว่า หรือ counts ไม่สอดคล้องกับ row ที่เปลี่ยนจริง

**ผล Scenario 3:** [x] PASS / [ ] FAIL

---

# 8. Scenario 4 — Guest export → User A import → auto-sync → fresh install pull กลับจาก cloud

นี่คือ scenario สำคัญที่สุดของฝั่ง User: imported rows ต้องถูก re-own เป็น User ที่ active และขึ้น cloud ต่อผ่าน flow ปกติ

## เตรียมก่อน scenario

1. เปิด Files ยืนยันไฟล์ `t8-<RUN>-guest-B.json` ยังอยู่
2. Clear storage หรือ uninstall/reinstall ให้ local DB ว่าง
3. เปิดแอป
4. เปิด network
5. Sign in Account A
6. รอ initial sync ของ Account A จบ
7. ตรวจว่า marker Guest `G PROJECT/G TASK V2/G EVENT/G SUB` รอบนี้ **ยังไม่มี** ใน User A ก่อน import
   - ถ้ามีเพราะเคยรัน smoke prefix เดิม ให้เปลี่ยน `<RUN>` ใหม่แล้วเริ่ม preparation ใหม่

## ขั้นตอน Import เป็น User A

1. ขณะ User A active เปิด Settings
2. กด **นำเข้าข้อมูล**
3. เลือก `t8-<RUN>-guest-B.json`
4. อ่าน summary
5. กลับ Lens ตรวจ Guest-source markers
6. **อย่ากด “ซิงก์ตอนนี้” ทันที**
7. รอ debounce/auto-sync ตามปกติ
8. เปิด Settings → Account/Sync แล้วดูว่า sync จบสำเร็จ / last successful sync อัปเดต

### Expected หลัง Import

- markers จากไฟล์ Guest ปรากฏใน **User A dataset**
- ไม่ต้อง claim Guest เพราะนี่คือ Import โดยตรง
- summary สำหรับ unique file B ควรเป็น **เพิ่ม 5 · แก้ไข 0 · ข้าม 0**
- deleted task ไม่แสดง
- app ยังใช้งานได้ระหว่าง/หลัง sync
- auto-sync ต้องเกิดเองจาก imported write; ไม่ควรต้องแก้ row อื่นเพื่อปลุก sync

## พิสูจน์ว่า cloud ได้ข้อมูลจริง

1. รอจน sync success
2. เปิด Files ยืนยันไฟล์ B ยังอยู่ เผื่อใช้เป็น evidence แต่ขั้นถัดไป **ห้าม Import B**
3. ถอนการติดตั้ง ChronoShifts
4. ติดตั้ง build เดิมใหม่
5. เปิดแอป
6. Sign in Account A
7. รอ startup sync/pull จบ
8. **ไม่กดนำเข้าข้อมูล**
9. ตรวจ Lens

### Expected หลัง fresh install รอบสอง

โดยไม่ import file ซ้ำ ต้องเห็น:

- `T8 <RUN> G PROJECT`
- `T8 <RUN> G TASK V2`
- `T8 <RUN> G EVENT`
- `T8 <RUN> G SUB`
- deleted task ยังไม่แสดง

ผลนี้พิสูจน์ end-to-end ว่า Import → `sync_pending`/write notification → cloud → fresh-device pull ทำงานจริง

## PASS / FAIL

**PASS** เมื่อ Guest-source rows กลายเป็น User A data และกลับมาหลัง fresh install จาก cloud โดยไม่ import ซ้ำ

**FAIL** ถ้า row import แล้วอยู่ local อย่างเดียว, auto-sync ไม่เกิด, fresh install ดึงกลับไม่ได้, ownership ผิด หรือ Guest source data ไปโผล่ใน Guest dataset หลัง import ขณะ User active

**ผล Scenario 4:** [x] PASS / [ ] FAIL

---

# 9. Scenario 5 — User A export → Fresh Guest import

พิสูจน์ทิศกลับว่าไฟล์จาก User สามารถกลายเป็น Guest-owned rows ได้

## เตรียมก่อน scenario

1. ยืนยันไฟล์ `t8-<RUN>-user-A.json` ยังอยู่และเปิดได้
2. ถอนการติดตั้ง/clear storage
3. ติดตั้ง/เปิดแอป
4. **อย่า sign in**
5. ยืนยันว่า active identity เป็น Guest และ User A markers ไม่อยู่ใน UI

## ขั้นตอน

1. Settings → **นำเข้าข้อมูล**
2. เลือก `t8-<RUN>-user-A.json`
3. กลับ Lens
4. ค้น User A markers ที่สร้างใน preparation
5. ลองแก้ User A-imported Task 1 ครั้งใน Guest mode แล้วบันทึก เพื่อยืนยัน row ใช้งานเป็น Guest data ปกติ

## Expected

- User A markers ปรากฏใน Guest dataset โดยไม่ต้อง sign in
- row ใช้งาน/แก้ไขได้แบบ Guest
- Import ไม่อาศัย `user_id` จากไฟล์
- ไม่มีการเปิด Account หรือสลับ identity เอง
- ถ้าไฟล์ User A มีข้อมูล User เก่าอื่นด้วย ข้อมูลเหล่านั้นอาจ import ตามไฟล์; criteria หลักคือ unique markers รอบนี้ต้องปรากฏและ active identity ยังเป็น Guest

## PASS / FAIL

**PASS** เมื่อ User export ถูก re-own เข้า Guest dataset จริง

**FAIL** ถ้า Import บังคับ sign-in, marker ไม่ปรากฏ, active identity เปลี่ยนเอง หรือ row ใช้งานไม่ได้ใน Guest mode

**ผล Scenario 5:** [x] PASS / [ ] FAIL

---

# 10. เตรียม safe JSON fixtures สำหรับ invalid/orphan scenarios

ไฟล์ชุดนี้เป็น **data fixture เท่านั้น** ไม่ใช่ DB fault injection สามารถสร้างบน PC แล้ว copy/adb push เข้า shared Downloads ได้

## 10.1 Unsupported version

สร้าง `t8-unsupported-version.json`:

```json
{
  "format": "chronoshifts-export",
  "version": 999,
  "exportedAt": "2026-10-03T00:00:00.000Z",
  "projects": [],
  "tasks": [],
  "events": [],
  "subscriptions": []
}
```

## 10.2 Malformed later row — ใช้พิสูจน์ no partial changes

สร้าง `t8-invalid-partial.json`:

```json
{
  "format": "chronoshifts-export",
  "version": 1,
  "exportedAt": "2026-10-03T00:00:00.000Z",
  "projects": [
    {
      "id": "33333333-3333-4333-8333-333333333333",
      "name": "T8 INVALID SHOULD NOT APPEAR",
      "color": "#112233",
      "start_date": null,
      "end_date": null,
      "created_at": "2026-10-03T00:00:00.000Z",
      "updated_at": "2026-10-03T00:00:00.000Z",
      "deleted_at": null
    }
  ],
  "tasks": [
    {
      "id": "44444444-4444-4444-8444-444444444444",
      "project_id": "33333333-3333-4333-8333-333333333333",
      "title": "T8 INVALID TASK",
      "done": "not-a-bool",
      "start_date": null,
      "end_date": null,
      "detail": "",
      "note": "",
      "created_at": "2026-10-03T00:00:00.000Z",
      "updated_at": "2026-10-03T00:00:00.000Z",
      "deleted_at": null
    }
  ],
  "events": [],
  "subscriptions": []
}
```

จุดสำคัญ: Project ด้านหน้า valid แต่ Task ด้านหลัง invalid ถ้า importer เขียน Project ก่อน validate ทั้งไฟล์ จะเห็น `T8 INVALID SHOULD NOT APPEAR` หลุดเข้าฐานข้อมูล ซึ่งถือว่า FAIL

## 10.3 Orphan Task/Event

สร้าง `t8-orphan.json`:

```json
{
  "format": "chronoshifts-export",
  "version": 1,
  "exportedAt": "2026-10-03T00:00:00.000Z",
  "projects": [],
  "tasks": [
    {
      "id": "11111111-1111-4111-8111-111111111111",
      "project_id": "99999999-9999-4999-8999-999999999999",
      "title": "T8 ORPHAN TASK",
      "done": false,
      "start_date": null,
      "end_date": null,
      "detail": "",
      "note": "",
      "created_at": "2026-10-03T00:00:00.000Z",
      "updated_at": "2026-10-03T00:00:00.000Z",
      "deleted_at": null
    }
  ],
  "events": [
    {
      "id": "22222222-2222-4222-8222-222222222222",
      "project_id": "99999999-9999-4999-8999-999999999999",
      "title": "T8 ORPHAN EVENT",
      "event_date": "2026-10-03",
      "start_time": "09:00",
      "end_time": "10:00",
      "kind": "online",
      "meeting_link": "",
      "travel_minutes": 30,
      "created_at": "2026-10-03T00:00:00.000Z",
      "updated_at": "2026-10-03T00:00:00.000Z",
      "deleted_at": null
    }
  ],
  "subscriptions": []
}
```

Project id ที่อ้างไม่มีทั้งใน file และ local DB ดังนั้น Task/Event ต้องตกเข้า Inbox

---

# 11. Scenario 6 — Unsupported / malformed file: clear error และไม่มี partial changes

## เตรียมก่อน scenario

1. ใช้ Guest state ที่มี marker baseline อย่างน้อย 1 รายการ เช่น `T8 <RUN> BASELINE KEEP`
2. ยืนยันว่าไม่มี `T8 INVALID SHOULD NOT APPEAR`
3. copy fixtures จากข้อ 10 เข้า shared folder

## 11.1 Unsupported version

1. Settings → นำเข้าข้อมูล
2. เลือก `t8-unsupported-version.json`
3. กลับ Settings

Expected:

- เห็นข้อความ **นำเข้าข้อมูลไม่สำเร็จ ไฟล์ไม่ถูกต้องหรือไม่รองรับ**
- baseline data ยังอยู่
- ไม่มี data ใหม่
- ปุ่มนำเข้าข้อมูลยังกดใหม่ได้

## 11.2 Malformed row หลัง valid Project

1. Settings → นำเข้าข้อมูล
2. เลือก `t8-invalid-partial.json`
3. กลับ Space
4. ค้น `T8 INVALID SHOULD NOT APPEAR`
5. กลับ Settings แล้วลอง import valid file A/B เพื่อยืนยัน retry path

Expected:

- แสดง error ชัดเจนเหมือนด้านบน
- **ต้องไม่พบ** `T8 INVALID SHOULD NOT APPEAR`
- **ต้องไม่พบ** `T8 INVALID TASK`
- baseline data เดิมยังอยู่ครบ
- valid retry ทำงานได้โดยไม่ restart

## PASS / FAIL

**PASS** เมื่อทั้ง unsupported และ malformed file ไม่ทิ้ง partial data และ retry ได้

**FAIL** ถ้า valid Project จาก malformed file หลุดเข้าฐานข้อมูล, data เดิมหาย, UI ค้าง, error ไม่ชัด หรือ retry ใช้ไม่ได้

**ผล Scenario 6:** [x] PASS / [ ] FAIL

---

# 12. Scenario 7 — Orphan Task/Event ต้องเข้า Inbox

## เตรียมก่อน scenario

- ใช้ Guest local state ที่ **ไม่มี** Project id จาก fixture
- ไม่ต้องแก้ DB
- ยืนยันว่าไม่มี `T8 ORPHAN TASK` / `T8 ORPHAN EVENT`

## ขั้นตอน

1. Settings → นำเข้าข้อมูล
2. เลือก `t8-orphan.json`
3. อ่าน summary
4. ไป Space หา `T8 ORPHAN TASK`
5. ไป Time/มุมมองที่เห็น Event หา `T8 ORPHAN EVENT`
6. เปิดทั้งสองรายการเพื่อดู Project association ถ้า UI แสดง

## Expected

- summary: **เพิ่ม 2 · แก้ไข 0 · ข้าม 0**
- Task ปรากฏใน **กล่องเข้า**
- Event ไม่มี Project ที่หายไปผูกค้างอยู่ และแสดงตาม semantics ของ Inbox/no-project ของแอป
- ไม่มี Project ปลอม `99999999-...` ถูกสร้างขึ้น
- app ไม่เกิด foreign-key error/crash

## PASS / FAIL

**PASS** เมื่อทั้ง Task และ Event import สำเร็จโดย project relation กลายเป็น no-project/Inbox

**FAIL** ถ้า import ล้มเพราะ FK, row หาย, row ยังอ้าง Project ที่ไม่มี หรือ importer สร้าง Project ปลอมเอง

**ผล Scenario 7:** [x] PASS / [ ] FAIL

---

# 13. Scenario 8 — Large text + TalkBack / semantics

Spec กำหนดให้ Import control รองรับ accessibility rules เดิม

## 13.1 Large system text — mandatory

1. Android Settings → Display / Accessibility → Font size
2. ปรับใหญ่สุดหรือใกล้ 2× เท่าที่เครื่องรองรับ
3. กลับ ChronoShifts
4. เปิด Settings
5. เลื่อนไปที่ **ส่งออกข้อมูล** และ **นำเข้าข้อมูล**
6. ตรวจ layout ของทั้งสอง control
7. กด **ส่งออกข้อมูล**
8. เมื่อ save picker เปิด ให้ Cancel
9. กลับ Settings แล้วกด **นำเข้าข้อมูล**
10. เมื่อ open picker เปิด ให้ Cancel

Expected:

- ทั้งแถวส่งออกและนำเข้าข้อมูลไม่ overflow/clip จนใช้งานไม่ได้
- title/description ยังอ่านได้
- touch target ของทั้งสอง control กดง่าย
- save picker และ import picker เปิดได้
- cancel จากทั้งสอง picker กลับ Settings ได้
- ไม่มี crash/hang

## 13.2 TalkBack — run ถ้าสภาพแวดล้อมอนุญาต

1. เปิด TalkBack
2. ChronoShifts → Settings
3. เลื่อน focus ไป Export control แล้ว Import control
4. ตรวจ label ของทั้งสอง
5. activate **นำเข้าข้อมูล**
6. Cancel picker แล้วกลับแอป

Expected:

- TalkBack อ่าน **ส่งออกข้อมูล** และ **นำเข้าข้อมูล** ถูกต้อง
- controls ประกาศเป็น action/button ที่กดได้
- ไม่มี semantics ซ้ำสอง controlต่อ action
- activate Import แล้วเปิด picker
- หลัง success/error summary ถ้ามี TalkBack ควรประกาศข้อความ live-region

ถ้าไม่สะดวกเปิด TalkBack ให้บันทึก NOT RUN; automated semantics widget test รองรับส่วนนี้ แต่ large-text Android จริงยัง mandatory

**ผล Large text:** [x] PASS / [ ] FAIL
**ผล TalkBack:** [x] PASS / [ ] NOT RUN / [ ] FAIL

---

# 14. Regression ที่ Android จริงต้องเช็ก — automated อย่างเดียวไม่พอ

รายการนี้เป็นเหตุผลที่ smoke รอบนี้ยังจำเป็นแม้ automated suite ผ่าน:

1. **Import picker/plugin registration จริง**
   - fake picker ใน widget testไม่พิสูจน์ Android Documents UI หรือ plugin registration

2. **อ่าน shared JSON file หลัง fresh reinstall**
   - automated repository testไม่พิสูจน์ SAF/file-provider path และ lifecycle หลัง uninstall/install

3. **Export file จาก app เอง Import กลับได้จริง**
   - code review เคยเจอ timestamp regex escape ผิดจน valid export ถูก reject
   - Scenario 2 ต้องจับ regression นี้บนไฟล์จริง

4. **Guest/User active identity wiring**
   - repository tests พิสูจน์ owner logic แต่ Scenario 4/5 พิสูจน์ Auth → ActiveOwner → ImportRepository wiring ใน build จริง

5. **Import → auto-sync trigger → cloud**
   - unit testพิสูจน์ `SyncWriteNotifier` แต่ Scenario 4 พิสูจน์ coordinator, auth state, network และ Supabase integration จริง

6. **Fresh install pull หลัง import**
   - เป็นหลักฐาน end-to-end ว่า row ไม่ได้ค้างแค่ local

7. **Cancel / return from Android picker**
   - widget state machine ไม่พิสูจน์ Android Back/Cancel lifecycle จริง

8. **large font / OEM insets / real touch target**
   - widget viewport regression ลดความเสี่ยงแต่แทนอุปกรณ์จริงไม่ได้ทั้งหมด

---

# 15. Scenario ที่ไม่ควรบังคับ fault-inject บน production/tester device

**Manual status ของทั้งหมวดนี้: N/A — automated-only**

กรณีด้านล่าง **ไม่ได้รันบน Android จริงโดยตั้งใจ** และไม่ถือเป็น manual FAIL เพราะต้อง forge state/ทำ fault injection ที่เสี่ยงทำ tester state เสีย หลักฐานใช้ automated regression ที่ระบุใต้แต่ละข้อแทน

ไม่ต้อง root เครื่อง, แก้ SQLite app DB, ทำ storage/provider พัง หรือ corrupt auth state เพื่อบังคับ failure ต่อไปนี้

## 15.1 Foreign-owner same-id collision

**Manual: N/A — automated-only**

Requirement: id เดียวกันที่มีอยู่ภายใต้ owner อื่นต้อง **skip และห้ามย้าย owner**

การสร้าง condition นี้ผ่าน UI ปกติทำยากเพราะ id เป็น UUID ที่แอปสร้าง และการแก้ local SQLite เพื่อ forge id/owner เสี่ยงทำ tester state เสีย

Automated test ที่พิสูจน์แทน:

`test/features/import/data/drift_import_repository_test.dart`

- `skips ids owned by another identity and imports orphan children into Inbox`

พิสูจน์ว่า foreign Project/Task ไม่ถูกขโมย owner และถูกนับ skipped

## 15.2 Transaction failure หลังเขียนบาง row

**Manual: N/A — automated-only**

ไม่ต้องสร้าง SQLite trigger หรือ corrupt DB บนมือถือเพื่อบังคับ write กลาง transaction ล้ม

Automated test:

- `rolls back all writes when a later row fails inside transaction`

พิสูจน์ว่า Project ที่เขียนก่อน Task failure ถูก rollback ทั้งหมด

Manual Scenario 6 ใช้ malformed-file pre-validation ซึ่งปลอดภัยกว่าและพิสูจน์ no-partial-change ที่ผู้ใช้เห็นจริง

## 15.3 Drift/domain constraint matrix ทั้งหมด

**Manual: N/A — automated-only**

ไม่ต้องทำไฟล์เสียทุกชนิดบนมือถือ เช่น:

- Project/Task end date ก่อน start date
- negative travel minutes
- negative price
- duplicate ids
- non-UUID ids
- timezone-less timestamps

Automated tests ใน `drift_import_repository_test.dart` พิสูจน์กรณีเหล่านี้แบบ deterministic แล้ว รวม regression:

- `rejects Project and Task date ranges that cannot sync`
- `rejects negative event travel minutes before writing anything`
- `rejects duplicate ids in one table before writing anything`
- `rejects non-UUID row ids before writing anything`
- `rejects timestamps without an explicit timezone before writing`
- `rejects Drift constraints before writing any valid earlier row`

Manual ใช้ Scenario 2 + 6 เป็นตัวแทน platform/UI integration

## 15.4 บังคับ Import picker/read failure ด้วย provider crash/permission sabotage

**Manual: N/A — automated-only**

ไม่ต้อง kill Documents provider, ทำ storage เต็ม หรือเปลี่ยน permission แบบผิดปกติ

Automated presentation test:

`test/features/import/presentation/import_settings_section_test.dart`

- `invalid import is clear and remains retryable`

พิสูจน์ failure state + live-region + retry

ถ้า file picker/read failure เกิดเองระหว่าง smoke ให้เก็บ screenshot/log แล้วตรวจว่า UI กลับมา retry ได้ แต่ไม่ต้องสร้าง failure เอง

---

# 16. Automated evidence ที่ใช้แทน fault injection

`test/features/import/data/drift_import_repository_test.dart` ครอบ:

- round-trip Export → Import
- User export → Guest ownership
- LWW newer/older
- foreign-owner collision
- User/Guest orphan → Inbox
- date-range/travel/domain constraints
- duplicate/non-UUID ids
- timestamp timezone validation
- malformed file = no writes
- unsupported version = no changes
- wrong format marker
- transaction rollback
- `sync_pending` และ User write notification

`test/features/import/presentation/import_settings_section_test.dart` ครอบ:

- success summary
- cancel no-op
- cancel หลัง success ไม่ทำลาย state เดิม
- error + retry
- live-region semantics
- mobile viewport + large text + minimum touch target

ฝั่ง Ticket 07:

- `test/features/export/data/drift_export_repository_test.dart`
- `test/features/export/presentation/export_settings_section_test.dart`

ครอบ content/schema/owner isolation/forbidden sync fields/save/cancel/error/semantics

---

# 17. Combined Ticket 07 + 08 closure checklist

Ticket 08 และ manual verification ที่ Ticket 07 ย้ายมารวมถือว่า PASS เมื่อ mandatory ทั้งหมดด้านล่างผ่าน:

- [x] Preparation — Guest A/B export และ User A export สร้าง/เปิดได้จริง
- [x] Ticket 07: Guest export file จริง มี schema/domain rows/tombstone และไม่มี owner/sync fields
- [x] Ticket 07: User A export ไม่รั่ว Guest markers
- [x] Ticket 07: Guest → User → Guest identity switch แล้ว export scope ถูกต้อง
- [x] Scenario 1 — Import picker cancel เป็น no-op และ retry ได้
- [x] Scenario 2 — fresh reinstall Guest round-trip จาก app-generated export ผ่าน
- [x] Scenario 3 — merge + LWW ทั้ง file-newer และ local-newer ผ่าน; local-only row ไม่หาย
- [x] Scenario 4 — Guest export → User A import → auto-sync → fresh install pull จาก cloud ผ่าน
- [x] Scenario 5 — User A export → Guest import ผ่าน
- [x] Scenario 6 — unsupported/malformed file error ชัดเจนและไม่มี partial changes
- [x] Scenario 7 — orphan Task/Event เข้า Inbox/no-project
- [x] Scenario 8.1 — large text Android จริงใช้งาน Import ได้
- [x] ไม่มี crash / hang / corrupted JSON / stuck picker ตลอด flow

TalkBack:

- [x] PASS
- [ ] NOT RUN — environment ไม่สะดวก; automated semantics ผ่าน
- [ ] FAIL

**Combined Ticket 07 + 08 Manual Android smoke:** [x] PASS / [ ] FAIL / [ ] NOT RUN YET

---

# 18. ถ้า FAIL ให้เก็บ evidence ก่อน reset

อย่ารีบ clear storage/uninstall ถ้ายังต้องเก็บ state หรือไฟล์ที่ผิดไว้ตรวจ

บันทึก:

- Scenario:
- Step ล่าสุดก่อน fail:
- Expected:
- Actual:
- Active identity: Guest / User A
- Network: online / offline
- Device / Android:
- Build/source HEAD:
- ชื่อไฟล์:
- file location:
- success/error summary ที่เห็น:
- marker ที่หาย/เกิน:
- screenshot หรือ screen recording ที่ไม่มี secret:
- Logcat ช่วงเกิดเหตุถ้ามี:
- ทำซ้ำได้หรือไม่:
- หลัง restart ยังเกิดหรือไม่:

ถ้า FAIL เกี่ยวกับ JSON ให้เก็บไฟล์ต้นฉบับไว้และ **อย่าแก้ไฟล์นั้นทับ**; copy เป็นไฟล์ใหม่ก่อนทดลองแก้เพื่อรักษา evidence
