# Ticket 05 — Manual Android Smoke: Multi-user isolation

เอกสารนี้ใช้ตรวจ Ticket 05 บน Android เครื่องจริงหรือ tester build ที่ใช้ Google/Supabase provider จริง โดยเน้นการสลับ local dataset บนเครื่องเดียวระหว่าง **Guest, User A และ User B** และพิสูจน์ว่า Project, Task, Event และ Subscription ของแต่ละ owner ไม่รั่วข้ามกัน

> เป้าหมายหลัก: A → logout → Guest → B → logout → Guest → A ต้องได้ dataset ที่ถูกต้องทุกครั้ง, local data ของแต่ละ User ต้องยังอยู่หลัง logout/restart, UI ต้องไม่แสดงข้อมูล owner อื่น, Task/Event ต้องเลือก Project ได้เฉพาะ owner ปัจจุบัน และ claim ของ User ใหม่ต้องไม่แตะ rows ของ User เก่า

## ผลทดสอบ 2026-09-27 — PASS

ผู้ใช้ยืนยันว่า manual Android smoke ด้านล่างผ่านครบทุกข้อบนเครื่องจริงแล้ว ส่วนข้อ 14 ที่ UI พิสูจน์ไม่ได้โดยตรง ยืนยันซ้ำด้วย automated integration/presentation tests ผ่านครบในวันที่ 2026-09-27

---

# 1. ก่อนเริ่ม

## 1.1 Build ที่ใช้ทดสอบ

ใช้ working tree ของ Ticket 05 และรัน Flutter ผ่าน FVM ของ repo นี้

ค่าที่ build ต้องได้รับ:

- `SUPABASE_URL`
- `SUPABASE_PUBLISHABLE_KEY` หรือ key ที่ project ปัจจุบันรองรับ
- `GOOGLE_WEB_CLIENT_ID`

ห้ามใส่ Google Web Client Secret ลง Flutter, source code, command line ที่แชร์ หรือเอกสารนี้

ตัวอย่าง PowerShell จาก root ของ repo:

```powershell
fvm flutter run `
  --dart-define=SUPABASE_URL=<YOUR_SUPABASE_URL> `
  --dart-define=SUPABASE_PUBLISHABLE_KEY=<YOUR_PUBLISHABLE_KEY> `
  --dart-define=GOOGLE_WEB_CLIENT_ID=<YOUR_WEB_CLIENT_ID>
```

ถ้ามีหลาย device:

```powershell
fvm flutter devices
fvm flutter run -d <DEVICE_ID> `
  --dart-define=SUPABASE_URL=<YOUR_SUPABASE_URL> `
  --dart-define=SUPABASE_PUBLISHABLE_KEY=<YOUR_PUBLISHABLE_KEY> `
  --dart-define=GOOGLE_WEB_CLIENT_ID=<YOUR_WEB_CLIENT_ID>
```

## 1.2 อุปกรณ์และบัญชี

ต้องมีอย่างน้อย:

- Android จริง 1 เครื่อง
- Google test account A
- Google test account B
- ทั้ง A และ B ต้อง sign in ผ่าน Google/Supabase ได้จริง
- ถ้า Google OAuth app ยังอยู่สถานะ Testing ให้ทั้ง A และ B อยู่ใน Test users

อย่าใช้บัญชีเดียวกันแทน A/B เพราะ Ticket 05 ต้องพิสูจน์ owner id คนละค่า

## 1.3 เริ่มจาก app state ที่ควบคุมได้

แนะนำให้เริ่มจาก app data ใหม่เพื่อให้ marker ในเอกสารนี้ตีความได้แน่นอน

ผ่าน Android UI:

`Settings → Apps → ChronoShifts → Storage → Clear data / Clear storage`

หรือ ADB:

```powershell
adb shell pm clear com.chronoshift.chronoshifts
```

หลัง clear data:

- [x] เปิด ChronoShifts แล้ว Splash ไป Space โดยไม่มี Login gate
- [x] Settings แสดงสถานะ Guest / ทางเข้าสู่ระบบ
- [x] ยังไม่มี marker จากการทดสอบรอบก่อน

> ถ้าไม่สามารถ Clear data ได้ ให้จดข้อมูลเก่าที่มีอยู่ก่อนเริ่ม และใช้ชื่อ marker ด้านล่างแบบตรงตัวเพื่อแยกของ Ticket 05 ออกจากข้อมูลเดิม

---

# 2. Marker ที่ใช้ตลอด smoke

ให้ใช้ชื่อเหล่านี้ตรง ๆ เพื่อมองเห็นการรั่วข้าม owner ได้ง่าย

## Guest

- Project: `T5 GUEST PROJECT`
- Task: `T5 GUEST TASK`
- Event: `T5 GUEST EVENT`
- Subscription: `T5 GUEST SUB`

## User A

- Project: `T5 USER A PROJECT`
- Task: `T5 USER A TASK`
- Event: `T5 USER A EVENT`
- Subscription: `T5 USER A SUB`

## User B

- Project: `T5 USER B PROJECT`
- Task: `T5 USER B TASK`
- Event: `T5 USER B EVENT`
- Subscription: `T5 USER B SUB`

สำหรับ Event ให้เลือกวันที่ที่จำง่ายและใช้วันเดียวกันทั้ง Guest/A/B เช่นวันที่กำลังทดสอบ เพื่อให้เปรียบเทียบใน Time ได้ตรงกัน

---

# 3. Smoke 1 — สร้าง Guest dataset และตรวจทั้งสาม Lens

## ขั้นตอน

1. อยู่ใน Guest mode
2. สร้าง Project ชื่อ `T5 GUEST PROJECT`
3. สร้าง Task ชื่อ `T5 GUEST TASK` และผูกกับ `T5 GUEST PROJECT`
4. สร้าง Event ชื่อ `T5 GUEST EVENT` และผูกกับ `T5 GUEST PROJECT`
5. สร้าง Subscription ชื่อ `T5 GUEST SUB`
6. เปิด Space
7. เปิด Time ที่วันที่ของ `T5 GUEST EVENT`
8. เปิด Sub

## ต้องได้ผล

- [x] Space เห็น `T5 GUEST PROJECT` / `T5 GUEST TASK`
- [x] Time เห็น `T5 GUEST EVENT`
- [x] Sub เห็น `T5 GUEST SUB`
- [x] Task เปิดแก้ไขแล้ว Project เป็น `T5 GUEST PROJECT`
- [x] Event เปิดแก้ไขแล้ว Project เป็น `T5 GUEST PROJECT`
- [x] CRUD ของ Guest ทำงานตามปกติ

**ผล Smoke 1:** [x] PASS / [ ] FAIL

---

# 4. Smoke 2 — Sign in User A โดย Decline Guest claim แล้วสร้าง User A dataset

Ticket 05 ต้องทดสอบ isolation ก่อน จึง **อย่า claim Guest ชุดแรกเข้า A** ใน scenario นี้

## ขั้นตอน Sign in A

1. เปิด Settings → Account
2. กดเข้าสู่ระบบด้วย Google
3. เลือก account A
4. ถ้าเห็นคำถามเชื่อมข้อมูล Guest ให้เลือก **ใช้บัญชีโดยไม่เชื่อมข้อมูล**
5. กลับ Space / Time / Sub

## ต้องได้ผลทันที

- [x] Account UI แสดง identity ของ User A
- [x] `T5 GUEST PROJECT` และ `T5 GUEST TASK` ไม่เห็นใน Space
- [x] `T5 GUEST EVENT` ไม่เห็นใน Time
- [x] `T5 GUEST SUB` ไม่เห็นใน Sub
- [x] ถ้า A ยังไม่มีข้อมูล Lens ต่าง ๆ ต้องเป็น dataset ของ A ที่ว่าง ไม่ใช่ Guest dataset

## สร้างข้อมูลของ A

1. สร้าง `T5 USER A PROJECT`
2. สร้าง `T5 USER A TASK` ผูกกับ Project A
3. สร้าง `T5 USER A EVENT` ผูกกับ Project A
4. สร้าง `T5 USER A SUB`

## ตรวจ isolation ของ A

- [x] Space เห็นเฉพาะ marker ของ A ไม่เห็น marker Guest
- [x] Time เห็น Event A ไม่เห็น Event Guest
- [x] Sub เห็น Sub A ไม่เห็น Sub Guest
- [x] เปิด Task A form แล้วรายการ Project ต้องมี Project A
- [x] Task A form ต้องไม่มี `T5 GUEST PROJECT`
- [x] เปิด Event A form แล้วรายการ Project ต้องมี Project A
- [x] Event A form ต้องไม่มี `T5 GUEST PROJECT`

**ผล Smoke 2:** [x] PASS / [ ] FAIL

---

# 5. Smoke 3 — Stale Space project filter ต้องไม่ทำ dataset ถัดไปหาย

นี่คือ regression โดยตรงของ Ticket 05: Project filter เป็น local UI state และอาจยังถือ project id ของ User A หลัง owner เปลี่ยน

## เตรียม

1. ขณะ User A active ให้เข้า Space
2. เลือก filter ที่ `T5 USER A PROJECT`
3. ยืนยันว่า Space เห็น `T5 USER A TASK`

## Sign out A โดยไม่รีเซ็ต process

1. เปิด Settings
2. กดออกจากระบบ
3. ยืนยัน logout
4. กลับ Space

## ต้องได้ผล

- [x] ตอน Guest active Space **ไม่เป็นหน้าว่างเพราะ filter ของ A**
- [x] Space เห็น `T5 GUEST TASK`
- [x] Space ไม่เห็น `T5 USER A TASK`
- [x] Time ไม่เห็น `T5 USER A EVENT`
- [x] Sub ไม่เห็น `T5 USER A SUB`
- [x] Settings ไม่มี profile A และกลับเป็น Guest

ถ้า Space ว่างทั้งที่ `T5 GUEST TASK` ยังอยู่ ถือว่า FAIL แม้ repository isolation จะถูกต้อง เพราะ stale filter กำลังซ่อน dataset ของ owner ใหม่

**ผล Smoke 3:** [x] PASS / [ ] FAIL

---

# 6. Smoke 4 — Sign in User B และสร้าง dataset B โดยข้อมูล A/Guest ต้องไม่รั่ว

## ขั้นตอน

1. จาก Guest เปิด Settings → Account
2. Sign in ด้วย Google account B
3. ถ้ามี Guest claim prompt ให้เลือก **ใช้บัญชีโดยไม่เชื่อมข้อมูล**
4. เปิด Space / Time / Sub

## ก่อนสร้าง B ต้องได้ผล

- [x] Account UI แสดง User B ไม่ใช่ A
- [x] ไม่เห็น Guest markers
- [x] ไม่เห็น User A markers
- [x] Space ไม่กลายเป็นหน้าว่างเพราะ filter Project A ที่เคยเลือกไว้

## สร้าง B dataset

1. สร้าง `T5 USER B PROJECT`
2. สร้าง `T5 USER B TASK` ผูกกับ Project B
3. สร้าง `T5 USER B EVENT` ผูกกับ Project B
4. สร้าง `T5 USER B SUB`

## ตรวจ UI isolation และ Project reference

- [x] Space เห็น Task/Project B และไม่เห็น A/Guest
- [x] Time เห็น Event B และไม่เห็น A/Guest
- [x] Sub เห็น Sub B และไม่เห็น A/Guest
- [x] Task form ของ B แสดง Project B
- [x] Task form ของ B ไม่มี Project A และ Guest Project
- [x] Event form ของ B แสดง Project B
- [x] Event form ของ B ไม่มี Project A และ Guest Project

> Manual UI ไม่ควรมีทางพิมพ์ foreign Project id เอง ดังนั้นการ forge cross-owner Project id ที่ repository/data boundary ให้ยืนยันด้วย automated test `test/core/ownership/multi_user_isolation_test.dart`; smoke นี้พิสูจน์ว่า UI path ไม่เปิดตัวเลือก Project ของ owner อื่น

**ผล Smoke 4:** [x] PASS / [ ] FAIL

---

# 7. Smoke 5 — B logout → Guest ต้องคืน Guest dataset และเก็บ B ไว้

## ขั้นตอน

1. ขณะ User B active เปิด Settings
2. กดออกจากระบบ
3. ยืนยัน logout
4. เปิด Space / Time / Sub

## ต้องได้ผล

- [x] กลับ Guest
- [x] `T5 GUEST PROJECT` / `T5 GUEST TASK` กลับมา
- [x] `T5 GUEST EVENT` กลับมา
- [x] `T5 GUEST SUB` กลับมา
- [x] ไม่เห็น User A markers
- [x] ไม่เห็น User B markers
- [x] ไม่มีข้อมูลของ A/B ถูกลบจากเครื่องเพียงเพราะ logout

**ผล Smoke 5:** [x] PASS / [ ] FAIL

---

# 8. Smoke 6 — กลับเข้า User A ต้องได้ dataset A เดิม

Guest dataset อาจทำให้ claim prompt กลับมาได้ถ้า fingerprint ของ Guest เปลี่ยนจากครั้งที่ A เคย Decline หาก prompt แสดง ให้เลือก **ใช้บัญชีโดยไม่เชื่อมข้อมูล** เพื่อรักษา isolation scenario

## ขั้นตอน

1. จาก Guest Sign in ด้วย account A
2. Resolve claim prompt ด้วย Decline ถ้ามี
3. เปิด Space / Time / Sub

## ต้องได้ผล

- [x] Account เป็น A
- [x] `T5 USER A PROJECT` / `T5 USER A TASK` กลับมาโดยไม่ต้องสร้างใหม่
- [x] `T5 USER A EVENT` กลับมา
- [x] `T5 USER A SUB` กลับมา
- [x] ไม่เห็น Guest markers
- [x] ไม่เห็น User B markers
- [x] ownership ไม่ถูก reassign ตอน sign in ซ้ำ

## แก้ไขข้อมูล A เพื่อพิสูจน์ write scope

1. เปลี่ยนชื่อ Task A เป็น `T5 USER A TASK EDITED`
2. เปลี่ยนชื่อ Event A เป็น `T5 USER A EVENT EDITED`
3. เปลี่ยนชื่อ Subscription A เป็น `T5 USER A SUB EDITED`

ต้องได้ผล:

- [x] เห็นชื่อที่แก้แล้วขณะ A active
- [x] ไม่มี marker B/Guest เปลี่ยนตาม

**ผล Smoke 6:** [x] PASS / [ ] FAIL

---

# 9. Smoke 7 — Force-stop / restart ขณะ User A active ต้องคืน A โดยไม่ reassign

## ขั้นตอน

1. ขณะ A active และเห็น marker A ที่แก้แล้ว กด Home
2. Force-stop ChronoShifts จาก Android Settings หรือปิด process ตามวิธีทดสอบของเครื่อง
3. เปิด ChronoShifts ใหม่
4. รอ Splash จบ
5. เปิด Space / Time / Sub

## ต้องได้ผล

- [x] session A restore ได้ตาม behavior ของ Ticket 02/04
- [x] active dataset ยังเป็น User A
- [x] เห็น `T5 USER A TASK EDITED`
- [x] เห็น `T5 USER A EVENT EDITED`
- [x] เห็น `T5 USER A SUB EDITED`
- [x] ไม่เห็น Guest markers
- [x] ไม่เห็น User B markers
- [x] restart ไม่เปลี่ยน owner ของ rows ใด ๆ
- [x] ไม่มี forced Login gate ถ้า cached session A ยัง valid/offline-restorable

**ผล Smoke 7:** [x] PASS / [ ] FAIL

---

# 10. Smoke 8 — กลับ User B หลัง A restart ต้องได้ B dataset เดิม

## ขั้นตอน

1. Sign out A → Guest
2. ยืนยัน Guest markers กลับมา
3. Sign in B
4. ถ้ามี claim prompt และยังต้องการรักษา Guest dataset สำหรับส่วนนี้ ให้ Decline
5. เปิด Space / Time / Sub

## ต้องได้ผล

- [x] `T5 USER B PROJECT` / `T5 USER B TASK` ยังอยู่
- [x] `T5 USER B EVENT` ยังอยู่
- [x] `T5 USER B SUB` ยังอยู่
- [x] ไม่เห็น User A markers
- [x] ไม่เห็น Guest markers
- [x] User A rows ที่อยู่ในเครื่องไม่ถูก reassigned เข้า B

## ลบข้อมูลหนึ่งรายการของ B

ลบ `T5 USER B SUB`

- [x] Sub B หายขณะ B active
- [x] Sign out กลับ Guest แล้ว Guest Sub ยังอยู่
- [x] Sign in A แล้ว Sub A ยังอยู่
- [x] การ delete ของ B ไม่แตะ row owner อื่น

**ผล Smoke 8:** [x] PASS / [ ] FAIL

---

# 11. Smoke 9 — User B claim Guest data ต้องไม่แตะ User A

ทำส่วนนี้ **หลัง Smoke 1–8 ผ่าน** เพราะ claim จะเปลี่ยน ownership ของ Guest rows ทั้งชุดที่ยังเป็น Guest

ก่อนเริ่มให้ state เป็น Guest และต้องยังมี:

- `T5 GUEST PROJECT`
- `T5 GUEST TASK`
- `T5 GUEST EVENT`
- `T5 GUEST SUB`

User A rows ต้องยังอยู่บนเครื่องแต่ซ่อนอยู่ขณะ Guest active

## เพิ่ม Guest marker ใหม่ก่อน claim

สร้างเพิ่ม:

- Project: `T5 CLAIM PROJECT`
- Task: `T5 CLAIM TASK` ผูกกับ `T5 CLAIM PROJECT`
- Event: `T5 CLAIM EVENT` ผูกกับ `T5 CLAIM PROJECT`
- Subscription: `T5 CLAIM SUB`

## Sign in B

1. Sign in account B
2. Guest dataset เปลี่ยนจากครั้งก่อน จึงควรมี claim decision ตาม behavior ของ Ticket 03
3. ที่ prompt เลือก **เชื่อมข้อมูล Guest**

## หลัง claim ต้องได้ผล

- [x] User B active
- [x] B เห็น B dataset เดิมที่ยังเหลืออยู่
- [x] B เห็น Guest rows ที่ถูก claim เข้า B
- [x] B เห็น `T5 CLAIM PROJECT/TASK/EVENT/SUB`
- [x] `T5 CLAIM TASK` ยังอ้าง `T5 CLAIM PROJECT`
- [x] `T5 CLAIM EVENT` ยังอ้าง `T5 CLAIM PROJECT`
- [x] ไม่มี duplicate จาก claim
- [x] ไม่เห็น User A markers

## พิสูจน์ว่า User A ไม่ถูกแตะ

1. Sign out B
2. Sign in A
3. Resolve Guest claim prompt ตาม state ปัจจุบันถ้ามีโดย **อย่า claim** ในขั้นนี้
4. เปิด Space / Time / Sub

ต้องได้ผล:

- [x] `T5 USER A PROJECT` ยังอยู่
- [x] `T5 USER A TASK EDITED` ยังอยู่
- [x] `T5 USER A EVENT EDITED` ยังอยู่
- [x] `T5 USER A SUB EDITED` ยังอยู่
- [x] rows ของ A ไม่เปลี่ยนชื่อ ไม่หาย และไม่ย้ายไป B
- [x] A ไม่เห็น `T5 CLAIM ...` ที่ B claim ไปแล้ว
- [x] claim ของ B ไม่ reassign User A rows

**ผล Smoke 9:** [x] PASS / [ ] FAIL

---

# 12. Smoke 10 — Guest ใหม่หลัง User B claim ต้องยังเป็น Guest และไม่รั่วเข้า A/B

หลัง Smoke 9 Guest rows เดิมอาจถูก claim เข้า B หมดแล้ว จึงสร้าง Guest ชุดใหม่เพื่อพิสูจน์ว่า logout ไม่ทำ automatic reassignment

## ขั้นตอน

1. Sign out จาก User A ให้กลับ Guest
2. สร้าง Project `T5 GUEST AFTER CLAIM`
3. สร้าง Task `T5 GUEST AFTER CLAIM TASK` ผูกกับ Project นี้
4. ตรวจว่า Guest เห็นสอง marker นี้
5. Sign in A และ Decline claim ถ้ามี
6. ตรวจ Space
7. Sign out A
8. Sign in B และ Decline claim ถ้ามี
9. ตรวจ Space

## ต้องได้ผล

- [x] ตอน Guest เห็น `T5 GUEST AFTER CLAIM`
- [x] ตอน A active ไม่เห็น `T5 GUEST AFTER CLAIM`
- [x] ตอน B active ไม่เห็น `T5 GUEST AFTER CLAIM`
- [x] การ switch owner ไม่ย้าย Guest ใหม่เข้า A/B อัตโนมัติ
- [x] logout/restart/sign-in ไม่มี automatic reassignment

**ผล Smoke 10:** [x] PASS / [ ] FAIL

---

# 13. Detail / form leakage checklist

ใช้ dataset ที่มี A/B/Guest อยู่บนเครื่องแล้ว ตรวจอย่างน้อยหนึ่งรอบต่อ owner

## ขณะ Guest active

- [x] Space list/card ไม่มี A/B
- [x] Task detail/form ไม่มี Project A/B ให้เลือก
- [x] Time list/detail/form ไม่มี Event A/B
- [x] Event form ไม่มี Project A/B ให้เลือก
- [x] Sub list/form ไม่มี Subscription A/B

## ขณะ User A active

- [x] Space list/card ไม่มี Guest/B
- [x] Task detail/form ไม่มี Project Guest/B
- [x] Time list/detail/form ไม่มี Event Guest/B
- [x] Event form ไม่มี Project Guest/B
- [x] Sub list/form ไม่มี Subscription Guest/B

## ขณะ User B active

- [x] Space list/card ไม่มี Guest/A
- [x] Task detail/form ไม่มี Project Guest/A
- [x] Time list/detail/form ไม่มี Event Guest/A
- [x] Event form ไม่มี Project Guest/A
- [x] Sub list/form ไม่มี Subscription Guest/A

ถ้าพบชื่อของ owner อื่นใน list, detail, form, project selector หรือ summary ใด ๆ ถือว่า FAIL

---

# 14. สิ่งที่ manual UI พิสูจน์ไม่ได้โดยตรง

Ticket 05 กำหนดให้ create/update/delete และ Task/Event → Project integrity ถูก enforce ถึง repository/data path

Android UI ปกติไม่ควรเปิดทางให้:

- ระบุ `user_id` เอง
- ใส่ Project id ของ owner อื่นเอง
- update/delete row owner อื่นด้วย id ที่ forge เอง

ดังนั้นส่วนนี้ต้องอาศัย automated integration-style tests ประกอบ:

- `test/core/ownership/local_ownership_test.dart`
  - active owner scoped reads
  - writes stamp active owner
  - User อื่น update/delete row ที่ไม่ใช่ของตัวเองไม่ได้
  - Task/Event reject Project ของ owner อื่น
- `test/core/ownership/multi_user_isolation_test.dart`
  - Guest/A/B roundtrip
  - database reopen/restart retention
  - Task/Event cross-owner Project create/update rejection
  - User B claim เปลี่ยนเฉพาะ Guest-owned rows
- `test/features/auth/presentation/multi_user_isolation_app_test.dart`
  - Space / Time / Sub ไม่ render owner อื่น
  - stale Space project filter ไม่ซ่อน dataset ของ owner ใหม่

Manual smoke นี้เสริมสิ่งที่ automated test จำลองไม่ได้เต็ม ๆ ได้แก่ Google account A/B จริง, Supabase session จริง, Android lifecycle, logout/sign-in จริง และการสลับ Lens/form ผ่าน UI จริง

## ผล automated verification ของข้อ 14 — 2026-09-27

รันจาก workspace นี้ด้วย FVM:

```powershell
fvm flutter test test/core/ownership/local_ownership_test.dart test/core/ownership/multi_user_isolation_test.dart test/features/auth/presentation/multi_user_isolation_app_test.dart
```

ผลจริง: **16 tests passed, exit code 0**

ยืนยันได้ว่า:

- [x] reads ของ Project/Task/Event/Subscription ถูก scope ด้วย active owner
- [x] writes stamp active owner ลงทุก application table
- [x] User อื่น update/delete row ที่ไม่ใช่ของตัวเองไม่ได้
- [x] Task/Event create และ update ไม่สามารถอ้าง Project ของ owner อื่น
- [x] Guest/User A/User B สลับ dataset และ database reopen แล้ว ownership ยังอยู่ชุดเดิม
- [x] User B claim เปลี่ยนเฉพาะ rows ที่ยังเป็น Guest และไม่แตะ User A
- [x] Space/Time/Sub ไม่ render row ของ owner อื่น
- [x] stale Space project filter ของ owner เก่าไม่ซ่อน dataset ของ owner ใหม่

**ผลข้อ 14:** [x] PASS

---

# 15. Requirement-to-smoke coverage

| Ticket 05 requirement | Manual Android | Automated proof |
|---|---|---|
| A → logout → Guest → B → logout → A คืน dataset ถูกชุด | Smoke 2–8 | `multi_user_isolation_test.dart` |
| A/B local data ยังอยู่หลัง logout | Smoke 5, 6, 8 | repository roundtrip test |
| Guest แยกจาก User | Smoke 1–8, 10 | local ownership + presentation tests |
| Space/Time/Sub ไม่อ่าน owner อื่น | Smoke 2, 4, 6, 8, 13 | `multi_user_isolation_app_test.dart` |
| create/update/delete enforce active owner | Smoke 6, 8 + UI path | `local_ownership_test.dart` |
| Task/Event ห้าม Project owner อื่น | Smoke 2, 4, 13 | repository create/update rejection |
| User ใหม่ claim ห้ามแตะ User เก่า | Smoke 9 | claim integration tests |
| ไม่มี automatic reassignment ตอน switch/logout/restart | Smoke 5–10 | DB reopen + ownership tests |
| app restart ยังได้ dataset เดิม | Smoke 7 | DB reopen + auth/session tests |
| stale Space filter ไม่ซ่อน owner ใหม่ | Smoke 3, 4 | presentation regression test |

---

# 16. เกณฑ์ PASS ของ Ticket 05 manual smoke

Ticket 05 manual Android smoke ถือว่า PASS เมื่อทั้งหมดนี้จริง:

- [x] Smoke 1 Guest baseline PASS
- [x] Smoke 2 User A isolation PASS
- [x] Smoke 3 stale Space filter regression PASS
- [x] Smoke 4 User B isolation PASS
- [x] Smoke 5 B → Guest retention PASS
- [x] Smoke 6 Guest → A roundtrip PASS
- [x] Smoke 7 restart A PASS
- [x] Smoke 8 กลับ B + scoped delete PASS
- [x] Smoke 9 B claim ไม่แตะ A PASS
- [x] Smoke 10 Guest ใหม่ไม่ถูก reassign PASS
- [x] Detail/form leakage checklist ผ่านครบ
- [x] ขณะ Guest active ไม่มี A/B row โผล่
- [x] ขณะ A active ไม่มี Guest/B row โผล่
- [x] ขณะ B active ไม่มี Guest/A row โผล่
- [x] Task/Event project selector ไม่มี Project owner อื่น
- [x] logout ไม่ลบ local User dataset
- [x] restart ไม่ reassign owner
- [x] claim ของ B ไม่เปลี่ยน User A rows
- [x] ไม่มี crash, blank dataset จาก stale filter หรือ forced Login gate ที่ผิด flow

ถ้ามี marker ของ owner อื่นโผล่แม้เพียงชั่วคราวหลัง owner switch ให้ถือว่า FAIL และเก็บหลักฐานก่อน Clear app data

---

# 17. เมื่อ FAIL ให้เก็บอะไร

อย่า Clear data ทันที

จดอย่างน้อย:

1. step ที่ทำล่าสุด
2. active account ที่ Settings แสดง: Guest / A / B
3. Lens ที่เกิดปัญหา: Space / Time / Sub
4. marker ที่ **ควรเห็น**
5. marker ที่ **ไม่ควรเห็นแต่กลับเห็น**
6. มี Project filter ค้างอยู่หรือไม่
7. เป็นหลัง sign in / logout / claim / restart ขั้นไหน
8. network state ตอนเกิดปัญหา
9. ถ้ารัน debug ให้เก็บ console/log ที่เกี่ยวข้อง แต่ห้ามแชร์ token, key หรือ client secret
10. ถ้าเป็น form leakage ให้จดชื่อ Project ที่ปรากฏผิด owner

ถ้าเป็น stale filter regression ให้ลองจดลำดับ:

`A active → filter Project A → logout → Guest`

แล้วระบุว่า Guest task หายเพราะหน้าว่าง หรือมี A data รั่วออกมา

---

# 18. บันทึกผลทดสอบ

| รายการ | ค่า |
|---|---|
| วันที่ทดสอบ | 2026-09-27 |
| Branch / HEAD | `main` / `8f27754` |
| Flutter ผ่าน FVM | 3.44.0 |
| Device | |
| Android version | |
| App build/version | |
| Google account A | |
| Google account B | |
| Smoke 1 Guest baseline | [x] PASS / [ ] FAIL |
| Smoke 2 User A isolation | [x] PASS / [ ] FAIL |
| Smoke 3 stale filter | [x] PASS / [ ] FAIL |
| Smoke 4 User B isolation | [x] PASS / [ ] FAIL |
| Smoke 5 B → Guest | [x] PASS / [ ] FAIL |
| Smoke 6 Guest → A | [x] PASS / [ ] FAIL |
| Smoke 7 restart A | [x] PASS / [ ] FAIL |
| Smoke 8 กลับ B / delete isolation | [x] PASS / [ ] FAIL |
| Smoke 9 B claim ไม่แตะ A | [x] PASS / [ ] FAIL |
| Smoke 10 Guest after claim | [x] PASS / [ ] FAIL |
| Detail/form leakage | [x] PASS / [ ] FAIL |
| ภาพ / console / หมายเหตุ | |

**สถานะสุดท้าย:** [x] PASS / [ ] FAIL / [ ] NOT RUN YET

## Final automated verification — 2026-09-27

- [x] `fvm flutter analyze` — No issues found
- [x] ข้อ 14 targeted automated tests — 16 tests passed
- [x] `fvm flutter test --coverage` — 536 tests passed
- [x] `fvm dart run tool/check_coverage.dart` — coverage 96.0% ผ่านเกณฑ์ 80.0%
- [x] `git diff --check` — ผ่าน

**Ticket 05 verification:** PASS — manual Android smoke ผ่านครบตามผลที่ผู้ใช้ยืนยัน และ automated verification ผ่านครบ
