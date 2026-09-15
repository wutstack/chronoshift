# Ticket 03 — Manual Android Smoke: Guest data claim

เอกสารนี้ใช้ตรวจ flow จริงบน Android หลัง Ticket 03 โดยต้องใช้ Google/Supabase provider จริง ไม่ใช่ fake repository ใน test suite

> เป้าหมายหลัก: ยืนยันว่า Guest data ถูก claim เฉพาะเมื่อผู้ใช้ตัดสินใจ, ไม่มีข้อมูลข้าม User, ปิด/เปิด flow ใหม่ได้, และ restart ระหว่างรอตัดสินใจไม่ทำให้ User dataset ถูกเปิดเอง

## ก่อนเริ่ม

### Build ที่ใช้ทดสอบ

ใช้ build ที่มี Auth configuration จริงครบ:

- `SUPABASE_URL`
- `SUPABASE_PUBLISHABLE_KEY` หรือ key ที่ build ปัจจุบันรองรับ
- `GOOGLE_WEB_CLIENT_ID`

ห้ามใส่ Google Web Client Secret ลง Flutter, command line ที่แชร์, source code หรือเอกสารนี้

ตัวอย่างรันจาก root ของ repo ด้วย FVM:

```powershell
fvm flutter run ^
  --dart-define=SUPABASE_URL=<YOUR_SUPABASE_URL> ^
  --dart-define=SUPABASE_PUBLISHABLE_KEY=<YOUR_PUBLISHABLE_KEY> ^
  --dart-define=GOOGLE_WEB_CLIENT_ID=<YOUR_WEB_CLIENT_ID>
```

ถ้าใช้ PowerShell แบบหลายบรรทัด ให้ใช้ backtick แทน `^` หรือรันเป็นบรรทัดเดียว

### อุปกรณ์และบัญชี

แนะนำให้มี:

- Android จริง 1 เครื่อง
- Google test account A
- Google test account B สำหรับ scenario multi-user
- แอป build ล่าสุดของ working tree Ticket 03

ก่อนเริ่มแต่ละ scenario ให้จดว่าตอนนั้นกำลังอยู่ใน Guest / User A / User B และมีข้อมูลอะไรอยู่บ้าง เพื่อไม่ให้ผลจาก scenario ก่อนหน้าปะปนกัน

---

## Smoke 1 — Claim Guest data เข้า User A สำเร็จ

### เตรียมข้อมูล

1. ให้อยู่ในสถานะ Guest
2. สร้าง Project 1 รายการ เช่น `Guest Project`
3. สร้าง Task 1 รายการใน `Guest Project` เช่น `Guest Task`
4. สร้าง Event 1 รายการที่ผูกกับ `Guest Project` เช่น `Guest Event`
5. สร้าง Subscription 1 รายการ เช่น `Guest Sub`
6. ตรวจใน Space / Time / Sub ว่าเห็นข้อมูลทั้ง 4 รายการตามปกติ

### ทดสอบ

1. เปิด Settings
2. เปิด `บัญชี`
3. กด `เข้าสู่ระบบด้วย Google`
4. เลือก Google account A
5. หลัง Google/Supabase sign-in สำเร็จ **อย่าเพิ่งกด Claim**

### ต้องได้ผล

- เห็นหัวข้อ `เชื่อมข้อมูล Guest กับบัญชีนี้ไหม?`
- ข้อความต้องระบุชื่อ/email ของ account A ที่จะรับข้อมูล
- ถ้าในเครื่องมี Guest rows แค่ 4 รายการที่สร้างไว้ จำนวนที่แสดงต้องเป็น `4 รายการ`
- ก่อนเลือก Claim/Decline ชุดข้อมูล active ต้องยังเป็น Guest
- ห้ามมีการย้าย ownership อัตโนมัติทันทีที่ Google sign-in สำเร็จ

### กด Claim

1. กด `เชื่อมข้อมูล Guest`
2. รอให้ flow จบ
3. กลับไปดู Space / Time / Sub

### ต้องได้ผลหลัง Claim

- User A เป็น active dataset
- `Guest Project`, `Guest Task`, `Guest Event`, `Guest Sub` ยังอยู่ครบ
- Task ยังอยู่ใต้ `Guest Project`
- Event ยังอ้าง `Guest Project` เดิม
- ไม่มีข้อมูลหายหรือ duplicate
- เปิด Account แล้วต้องเป็น profile ของ account A
- ไม่ควรเห็น claim prompt ค้างอีก

**ผล Smoke 1:** [x] PASS

---

## Smoke 2 — ปิด Claim sheet แล้วต้องกลับมา resolve ได้

นี่คือ regression test ของ finding จาก code review

### เตรียม

1. Sign out กลับ Guest
2. สร้าง Guest data ใหม่อย่างน้อย 1 รายการ
3. Sign in ด้วย account A หรือ account ที่ต้องการทดสอบ
4. รอจน claim prompt แสดง

### ทดสอบ

1. ที่ claim prompt กด `กลับ` โดย **ยังไม่ Claim และไม่เลือกใช้บัญชีโดยไม่เชื่อมข้อมูล**
2. กลับมาที่ Settings

### ต้องได้ผล

- Settings ต้องมีรายการ `เชื่อมข้อมูล Guest`
- ห้ามแสดงสถานะเหมือน decision จบแล้ว
- Guest dataset ต้องยังเป็นชุดที่ active
- ข้อมูล Guest ต้องยังเห็นได้และไม่ถูกย้าย

### เปิดกลับ

1. กด `เชื่อมข้อมูล Guest` จาก Settings
2. claim prompt ต้องเปิดกลับมา
3. ต้องยังมีตัวเลือก:
   - `เชื่อมข้อมูล Guest`
   - `ใช้บัญชีโดยไม่เชื่อมข้อมูล`

**ผล Smoke 2:** [x] PASS

---

## Smoke 3 — Decline ต้องไม่แตะ Guest data

### เตรียม

เริ่มจาก Guest ที่มีอย่างน้อย:

- Project 1
- Task 1
- Event 1
- Subscription 1

### ทดสอบ

1. Sign in ด้วย account A
2. เมื่อ claim prompt แสดง กด `ใช้บัญชีโดยไม่เชื่อมข้อมูล`

### ต้องได้ผลทันที

- User A กลายเป็น active dataset
- Guest rows ต้องไม่ถูกเอามาแสดงปนใน User A dataset
- ถ้า User A ยังไม่มีข้อมูล หน้าหลักควรเป็น dataset ว่างของ User A

### พิสูจน์ว่า Guest data ยังอยู่

1. Sign out จาก account A
2. แอปกลับ Guest
3. เปิด Space / Time / Sub

### ต้องได้ผล

Guest data ที่มีอยู่ก่อน Sign in ต้องกลับมาเห็นครบเหมือนเดิม:

- Project เดิมอยู่
- Task เดิมอยู่และ relation กับ Project เดิมไม่เสีย
- Event เดิมอยู่และ relation กับ Project เดิมไม่เสีย
- Subscription เดิมอยู่

**ผล Smoke 3:** [x] PASS

---

## Smoke 4 — Force-stop / restart ระหว่างรอ Claim

นี่คือ regression test ของ finding สำคัญจาก code review: restart ต้องไม่ข้าม claim decision

### เตรียม

1. อยู่ Guest
2. สร้าง Guest data อย่างน้อย 1 รายการ
3. Sign in account A
4. รอจนเห็น `เชื่อมข้อมูล Guest กับบัญชีนี้ไหม?`
5. **ยังไม่กด Claim และยังไม่ Decline**

### Force-stop

1. ออกจากแอป
2. Force stop ChronoShift จาก Android Settings หรือปิด process ให้แอปเริ่มใหม่จริง
3. เปิด ChronoShift ใหม่

### ต้องได้ผลหลังเปิดใหม่

- Supabase session ของ account A อาจ restore ได้ แต่แอปต้องไม่เปิด User A dataset โดยข้าม decision
- ขณะ Guest data ยังเหลืออยู่ active dataset ต้องยังเป็น Guest จนกว่าจะตัดสินใจ
- เปิด Settings ต้องมีทางเข้า `เชื่อมข้อมูล Guest`
- เปิดรายการนั้นแล้วต้องเห็น claim prompt อีกครั้ง
- จากจุดนี้ Claim หรือ Decline ต้องทำงานตามปกติ

### ถือว่า FAIL ถ้า

- เปิดแอปใหม่แล้ว User A dataset active ทันทีทั้งที่ Guest data ยังรอการตัดสินใจ
- claim prompt หายและไม่มีทางเปิดกลับ
- Guest data ถูกเปลี่ยน owner เอง

**ผล Smoke 4:** [x] PASS

---

## Smoke 5 — User เดิมกลับมาแล้วไม่มี Guest ใหม่ ต้องไม่ถามซ้ำ

ใช้หลังจาก Smoke 1 ที่ Claim สำเร็จแล้ว

### ทดสอบ

1. User A มีข้อมูลที่ claim สำเร็จแล้ว
2. Sign out
3. **อย่าสร้าง Guest data ใหม่**
4. Sign in account A อีกครั้ง

### ต้องได้ผล

- User A dataset เปิดได้
- ข้อมูลที่เคย Claim กลับมาเห็นครบ
- ต้องไม่ถาม claim ซ้ำ เพราะ rows เหล่านั้นเป็นของ User A แล้ว ไม่ใช่ Guest
- ห้าม duplicate Project / Task / Event / Subscription

**ผล Smoke 5:** [x] PASS

---

## Smoke 6 — User A / Guest / User B isolation

ต้องใช้ Google account A และ B คนละ Supabase User id

### เตรียม User A

1. Sign in A
2. ให้ A มีข้อมูลของตัวเองอย่างน้อย 1 รายการ เช่น Project `A Private`
3. Sign out A

### สร้าง Guest ใหม่

1. ตอนเป็น Guest สร้าง Project `New Guest`
2. สร้าง Task `New Guest Task` ใน Project นี้
3. ถ้าสะดวก สร้าง Event และ Subscription ของ Guest เพิ่มด้วย

### Sign in User B

1. เปิด Account
2. Sign in ด้วย Google account B
3. รอ claim prompt

### ต้องได้ผลก่อน Claim

- prompt ต้องเกิดเพราะมี `New Guest` data
- ห้ามเอา `A Private` มานับเป็น Guest
- ก่อนตัดสินใจ active dataset ยังเป็น Guest

### Claim เป็น B

1. กด `เชื่อมข้อมูล Guest`
2. ตรวจ User B dataset

### ต้องได้ผล

- B เห็น `New Guest` / `New Guest Task`
- B ต้องไม่เห็น `A Private`
- relation ของ Guest Project/Task/Event ที่ claim ให้ B ยังถูกต้อง

### กลับไปตรวจ A

1. Sign out B
2. Sign in A
3. ตรวจ A dataset

### ต้องได้ผล

- `A Private` ยังอยู่ครบ
- ข้อมูลที่ B claim ไปต้องไม่โผล่ใน A
- ไม่มี row ของ A ถูกเปลี่ยน owner เป็น B

**ผล Smoke 6:** [x] PASS

---

## Smoke 7 — Claim failure / retry boundary

การบังคับ SQLite transaction ให้ fail บน Android production build โดยจงใจไม่ควรทำผ่านการแก้ฐานข้อมูลสด เพราะเสี่ยงทำข้อมูล tester เสียและไม่ใช่ provider smoke ที่เหมาะสม

Ticket 03 มี automated real-SQLite test ที่สร้าง trigger ให้ `subscriptions` update ล้มเหลว แล้วพิสูจน์ว่า:

- Project rollback
- Task rollback
- Event rollback
- Subscription rollback
- ไม่มี half-claim
- retry หลังเอา trigger ออกสำเร็จ

ดังนั้น manual Android smoke **ไม่ต้อง corrupt DB เพื่อสร้าง failure** เว้นแต่ภายหลังมี debug-only fault-injection ที่ออกแบบมาสำหรับ QA โดยเฉพาะ

สิ่งที่ควรสังเกตบนเครื่องจริงระหว่าง Smoke 1–6 คือ ถ้ามี error จริงเกิดขึ้นโดยธรรมชาติ:

- Guest dataset ต้องยัง active
- UI ต้องแสดง error ที่เข้าใจได้
- ต้องยัง retry Claim ได้
- ต้องยังเลือก `ใช้บัญชีโดยไม่เชื่อมข้อมูล` ได้

**ผล Smoke 7:** [x] Automated rollback test PASS / manual fault injection N/A

---

# เกณฑ์ผ่าน Ticket 03 manual smoke

ถือว่า manual smoke ผ่านเมื่อ:

- [x] Smoke 1–6 เป็น PASS ทั้งหมด
- [x] Smoke 7 automated rollback/retry test ยังผ่าน
- [x] ไม่มี User A/User B/Guest data leak
- [x] ไม่มี silent claim
- [x] restart ระหว่าง pending decision ไม่ bypass decision
- [x] ปิด claim sheet แล้วเปิดกลับมา resolve ได้
- [x] relations Project ↔ Task/Event ไม่เสียหลัง Claim

ถ้ามีข้อใด FAIL ให้หยุดและจด scenario + ขั้นตอนที่ทำ + actual result ก่อนแก้โค้ด เพื่อให้ reproduce ได้

---

# บันทึกผลทดสอบ

| รายการ | ค่า |
|---|---|
| วันที่ทดสอบ | 2026-09-15 |
| Branch / commit หรือคำอธิบาย working tree | Ticket 03 working tree ก่อน commit |
| Flutter ผ่าน FVM | 3.44.0 |
| Device | Android real device / tester build |
| Android version | |
| App build/version | Ticket 03 latest working tree |
| Google account A | test account A |
| Google account B | test account B |
| Smoke 1 Claim success | [x] PASS |
| Smoke 2 Close/reopen decision | [x] PASS |
| Smoke 3 Decline | [x] PASS |
| Smoke 4 Restart pending | [x] PASS |
| Smoke 5 Returning User | [x] PASS |
| Smoke 6 A/B isolation | [x] PASS |
| Smoke 7 rollback automated / manual N/A | [x] PASS / N/A |
| ภาพ/Logcat/หมายเหตุ | Manual Android smoke ผ่านทั้งหมดตามการยืนยันของผู้ทดสอบ |
