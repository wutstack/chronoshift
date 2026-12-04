# Ticket 04 — Manual Android Smoke: Offline session hardening

เอกสารนี้ใช้ยืนยัน behavior ของ Ticket 04 บน Android เครื่องจริง โดยเน้นสิ่งที่ automated test จำลองได้ไม่ครบ: persisted Supabase session, Android lifecycle `paused/resumed`, network off/on จริง และการคง active local dataset ที่ถูกต้องระหว่าง User/Guest

> เป้าหมายหลัก: User ที่เคยเข้าสู่ระบบต้องยังเปิดและใช้ local dataset ของตัวเองได้เมื่อออฟไลน์หรือ refresh ชั่วคราวล้มเหลว โดย **ห้าม** ถูกสลับเป็น Guest เพราะ network failure; explicit logout ต้องกลับ Guest อย่างตั้งใจ; confirmed revoked/invalid session ต้องหยุดเปิด User dataset แต่ห้ามลบ local rows ของ User

## หลักสำคัญก่อนทดสอบ

Smoke 1–5 ในเอกสารนี้เป็น **flow ต่อเนื่องตามลำดับ** ไม่ใช่ให้สร้าง baseline ใหม่ก่อนทุก Smoke

Marker แต่ละตัวมีความหมายดังนี้:

| Marker | Owner | สร้างเมื่อ | ควรเห็นเมื่อ |
|---|---|---|---|
| `T4 USER A ONLY` | User A | Baseline | User A active เท่านั้น |
| `T4 USER TASK` | User A | Baseline | User A active เท่านั้น |
| `T4 CREATED OFFLINE` | User A | Smoke 2 | User A active เท่านั้น |
| `T4 GUEST ONLY` | Guest | Baseline ก่อน sign in A | Guest active เท่านั้น |
| `T4 GUEST NEW` | Guest | Smoke 4 หลังพิสูจน์ returning A | Guest active เท่านั้น |

**ห้ามคาดหวังว่าจะเห็น User marker และ Guest marker พร้อมกัน** เพราะ owner-scoped query ต้องแสดงเพียง dataset ของ active owner

---

## 1. Prerequisites / configuration

### 1.1 Build configuration

ใช้ Android build จาก working tree ของ Ticket 04 และ Auth configuration จริงเหมือน Ticket 02/03:

- `SUPABASE_URL`
- `SUPABASE_PUBLISHABLE_KEY` หรือ `SUPABASE_ANON_KEY` สำหรับ project เก่า
- `GOOGLE_WEB_CLIENT_ID` ซึ่งต้องเป็น Google OAuth **Web client ID** ที่ Supabase Google provider ใช้

ตัวอย่าง PowerShell จาก root repo:

```powershell
fvm flutter run `
  --dart-define=SUPABASE_URL=<YOUR_SUPABASE_URL> `
  --dart-define=SUPABASE_PUBLISHABLE_KEY=<YOUR_PUBLISHABLE_KEY> `
  --dart-define=GOOGLE_WEB_CLIENT_ID=<YOUR_WEB_CLIENT_ID>
```

ถ้ารันบรรทัดเดียวให้เอา backtick ออก

### 1.2 Provider configuration

ก่อนเริ่ม Smoke 04 ให้ยืนยันว่า Ticket 02 provider setup ยังใช้ได้:

1. Supabase URL / publishable key มาจาก Supabase project ที่ใช้ทดสอบ
2. Google Web OAuth client ID มาจาก Google Cloud Console → APIs & Services → Credentials
3. Supabase Auth → Google provider เปิดอยู่ และตั้ง Google Web OAuth client ID + Web OAuth client secret ถูกต้อง
4. Google Cloud มี Android OAuth client สำหรับ package `com.chronoshift.chronoshifts` และ SHA-1/SHA-256 ของ signing key ที่ใช้ทดสอบ
5. ห้ามใส่ Google Web Client Secret, Supabase service-role key, access token หรือ refresh token ลง Flutter `--dart-define`, source code, screenshot หรือเอกสารนี้

ถ้า Google sign-in จริงยังไม่ผ่าน ให้แก้ provider/config ตาม `02-google-signin-android-smoke.md` ก่อน

### 1.3 อุปกรณ์

ต้องมี:

- Android เครื่องจริง 1 เครื่อง
- Wi-Fi และ mobile data ที่เปิด/ปิดได้ หรือ Airplane mode
- Google test account A ที่ sign in กับ Supabase project นี้ได้
- build ล่าสุดของ Ticket 04
- สามารถเข้า Android Settings → Apps → ChronoShift → Force stop ได้

ใช้ test account / test project สำหรับ session invalidation; อย่าทดลอง revoke/ban กับ production account

### 1.4 สิ่งที่ต้องจด

บันทึกไว้ท้ายเอกสาร:

- วันที่ทดสอบ
- Android device / Android version
- branch / HEAD หรือคำอธิบาย working tree
- Flutter version
- Google account A เป็น alias เช่น `test-account-A`
- network ที่ใช้

---

## 2. Baseline — ทำครั้งเดียวก่อน Smoke 1

Baseline นี้ตั้งใจ reproduce regression จริงของ Ticket 03 + 04: มี Guest data อยู่, User A เลือก **ไม่เชื่อมข้อมูล**, แล้วต้องยัง restore User A ได้หลัง offline restart โดย Guest rows เดิมยังอยู่ในเครื่องแต่ถูกซ่อน

### Step A — ทำ test storage ให้สะอาดก่อนเริ่มรอบนี้

ทำเพียงครั้งเดียวก่อนสร้าง baseline:

1. ใช้เครื่อง/installation ที่เป็น test data ซึ่งล้างได้
2. ถ้ามีข้อมูลจาก smoke เก่าปะปน ให้ Android Settings → Apps → ChronoShift → Storage → Clear storage / Clear data หรือ reinstall test build
3. เปิด ChronoShift ใหม่
4. ตอนนี้ต้องเป็น Guest dataset ว่าง
5. เปิด network และให้แน่ใจว่า Google/Supabase sign-in ใช้งานได้

> หลังจากข้อ 2 นี้แล้ว **ห้าม Clear storage / Clear data / reinstall** จนจบ Smoke 1–5 เพราะเราต้องพิสูจน์ persisted session, persisted Guest-claim decision และ local-row retention จริง

### Step B — สร้าง Guest marker ก่อน sign in

1. ขณะยังเป็น Guest ให้ไป Space
2. สร้าง Project ชื่อ **`T4 GUEST ONLY`**
3. ตรวจว่า Guest เห็น `T4 GUEST ONLY`
4. เปิด Settings และยืนยันว่า Account ยังเป็น Guest

### Step C — Sign in User A แล้ว Decline Guest claim

1. ไป Settings → `บัญชี`
2. กด `เข้าสู่ระบบด้วย Google`
3. เลือก account A
4. หลัง Google/Supabase sign-in สำเร็จ ต้องเห็น `เชื่อมข้อมูล Guest กับบัญชีนี้ไหม?`
5. ก่อนตัดสินใจ active dataset ต้องยังเป็น Guest และ `T4 GUEST ONLY` ยังเป็นข้อมูลที่กำลังใช้อยู่
6. กด **`ใช้บัญชีโดยไม่เชื่อมข้อมูล`**
7. กลับ Space
8. ตรวจว่า `T4 GUEST ONLY` **ไม่เห็น** หลัง User A กลายเป็น active owner
9. เปิด Settings และยืนยันว่าแสดง profile ของ account A

ถ้าไม่มี claim prompt ทั้งที่ `T4 GUEST ONLY` มีอยู่ ให้หยุด เพราะ Ticket 03 regression ยังไม่ผ่าน

### Step D — สร้าง User A marker

1. ขณะ User A active ให้สร้าง Project ชื่อ **`T4 USER A ONLY`**
2. สร้าง Task ใต้ Project นี้ชื่อ **`T4 USER TASK`**
3. ตรวจว่า Space เห็น `T4 USER A ONLY`
4. เปิด Project แล้วตรวจว่าเห็น `T4 USER TASK`
5. ตรวจว่า `T4 GUEST ONLY` ยัง **ไม่เห็น**

Baseline พร้อมเมื่อ:

- User A active
- session ใช้งาน online ได้
- `T4 USER A ONLY` และ `T4 USER TASK` เป็น User A-owned rows
- `T4 GUEST ONLY` ยังอยู่ในเครื่องในฐานะ Guest-owned row แต่ถูกซ่อน
- User A ได้ตัดสินใจ Decline Guest dataset ชุดนี้แล้ว

---

# Smoke 1 — Offline cold start ต้องเปิด User A dataset เดิมโดยไม่มี login gate

ครอบ requirement:

- cached/offline User ต้องยัง activate User dataset เดิม
- startup ต้องไม่บังคับ Login
- network failure ต้องไม่เปลี่ยน owner เป็น Guest

### เตรียม

1. เริ่มจาก baseline ด้านบน
2. network ยังเปิด
3. อยู่ User A และ Space เห็น `T4 USER A ONLY`
4. เปิด Settings ยืนยัน profile A
5. ไป Android Settings → Apps → ChronoShift → **Force stop**
6. ปิด Wi-Fi
7. ปิด mobile data หรือเปิด Airplane mode ให้แน่ใจว่าไม่มี internet

### ขั้นตอนทดสอบบน Android

1. เปิด ChronoShift ใหม่จาก launcher ขณะ offline
2. รอ Splash จบ
3. เปิด Space ถ้าไม่ได้อยู่ Space
4. ตรวจว่า **เห็น `T4 USER A ONLY`**
5. เปิด `T4 USER A ONLY` แล้วตรวจว่า **เห็น `T4 USER TASK`**
6. ตรวจว่า **ไม่เห็น `T4 GUEST ONLY`**
7. เปิด Settings
8. ตรวจว่า Account ยังแสดง profile ของ User A
9. ตรวจว่าไม่มี `เชื่อมข้อมูล Guest` หรือ claim prompt เปิดซ้ำสำหรับ Guest dataset ชุดเดิมที่ A Decline ไปแล้ว

### Expected result

- แอปผ่าน Splash เข้า shell/Space ได้ตามปกติ
- ไม่มี Login gate และไม่บังคับ sign in
- cached/offline identity ของ User A ยังคงเป็น active owner
- `T4 USER A ONLY` และ `T4 USER TASK` ยังเห็น
- `T4 GUEST ONLY` ไม่เห็น แม้ Guest row นั้นยังอยู่ใน local DB
- Guest claim decision เดิมของ User A ถูก restore จึงไม่ถามซ้ำสำหรับ Guest row set เดิม
- Settings ยังแสดง User A ไม่ใช่ Guest
- ไม่มี raw SDK error เช่น `AuthException`, `SocketException`, `refresh_token...`, status code หรือ stack trace
- local User/Guest rows ไม่ถูกลบหรือเปลี่ยน owner เพราะ offline restart

> cold start อาจยังไม่แสดงข้อความ `ออฟไลน์อยู่...` ทันที หาก Supabase SDK restore persisted session จากเครื่องได้ก่อน refresh; Smoke 2 จะ trigger lifecycle resume เพื่อบังคับตรวจ transient offline behavior เพิ่ม

### PASS

PASS เมื่อเปิดแบบ offline แล้วยังเข้าถึง User A dataset เดิมได้โดยไม่ถูกส่งเป็น Guest/Login

### FAIL

FAIL ถ้าเกิดข้อใดข้อหนึ่ง:

- Account กลายเป็น Guest
- `T4 GUEST ONLY` โผล่แทน User dataset
- claim prompt ของ Guest dataset ชุดเดิมเปิดซ้ำ ทั้งที่ A เคย Decline แล้ว
- `T4 USER A ONLY` หรือ `T4 USER TASK` หายเพราะ startup เลือก dataset ผิด
- ถูกส่งไปหน้า Login/Account อัตโนมัติ
- ต้องเปิด network ก่อนจึงเข้า Space ได้
- local User rows ถูกลบ/เปลี่ยน owner

**ผล Smoke 1:** [x] PASS

---

# Smoke 2 — Resume ขณะ offline / transient refresh failure ต้องไม่ demote User

ครอบ requirement: timeout/DNS/socket/refresh failure ชั่วคราวต้องไม่สลับ dataset ไป Guest และ app resume ต้องไม่รบกวน local usage

### เตรียม

ต่อจาก Smoke 1:

- ยัง offline
- User A active
- `T4 USER A ONLY` ยังเห็น

### ขั้นตอนทดสอบ

1. อยู่หน้า Space และยืนยันว่าเห็น `T4 USER A ONLY`
2. กด Home เพื่อส่ง ChronoShift ไป background
3. เปิด ChronoShift จาก recent apps เพื่อให้ app เข้า `resumed`
4. รอ UI settle
5. เปิด Settings
6. ตรวจ profile และข้อความใต้ account section
7. กลับ Space
8. สร้าง Project ใหม่ชื่อ **`T4 CREATED OFFLINE`**
9. เปิด Project นี้และสร้าง Task test 1 รายการถ้าสะดวก
10. สลับ Space → Time → Sub → Space เพื่อยืนยันว่า shell ยังใช้ได้

### Expected result

- resume ไม่เด้งไป Guest และไม่เปิด Login
- User A ยังคง active
- `T4 USER A ONLY` ยังเห็น
- Settings ยังแสดง profile A
- หลัง offline refresh attempt ควรเห็นข้อความ:
  - `ออฟไลน์อยู่ ข้อมูลในเครื่องของบัญชีนี้ยังใช้งานได้`
- ไม่มี raw SDK error/code
- local CRUD ใช้งานได้
- `T4 CREATED OFFLINE` แสดงใน User A dataset ทันที

### PASS

PASS เมื่อ lifecycle resume + transient offline refresh ไม่เปลี่ยน owner และ local CRUD ยังใช้ได้

### FAIL

- Account กลายเป็น Guest
- User A marker หายเพราะ dataset switch
- refresh ทำให้ route เปลี่ยนเอง
- UI แสดง technical exception/code
- local CRUD ถูก block เพื่อรอ auth/network

**ผล Smoke 2:** [x] PASS

---

# Smoke 3 — กลับ online แล้ว refresh สำเร็จโดย dataset ไม่สลับ owner

ครอบ requirement: connectivity กลับมาแล้ว app retry/refresh session ได้โดยไม่รบกวน local usage

### เตรียม

ต่อจาก Smoke 2:

- User A active
- มี `T4 USER A ONLY`
- มี `T4 CREATED OFFLINE`
- ตอนเริ่มยัง offline

### ขั้นตอนทดสอบ

1. เปิด Wi-Fi หรือ mobile data กลับมา
2. รอจน Android ใช้ internet ได้จริง
3. กด Home
4. เปิด ChronoShift จาก recent apps เพื่อ trigger `resumed`
5. รอ UI settle
6. ตรวจ Space ว่าเห็น `T4 USER A ONLY` และ `T4 CREATED OFFLINE`
7. เปิด Settings ตรวจ profile A
8. ตรวจว่าข้อความ `ออฟไลน์อยู่...` หายหลัง refresh สำเร็จ
9. ไป Android Settings → Apps → ChronoShift → Force stop โดย **network ยังเปิด**
10. เปิด ChronoShift ใหม่จาก launcher
11. รอ Splash จบแล้วตรวจ Space และ Settings อีกครั้ง

### Expected result

- ห้ามมีช่วงที่ active owner กลายเป็น Guest เพราะ online refresh
- `T4 USER A ONLY` และ `T4 CREATED OFFLINE` อยู่ครบ
- Settings ยังเป็น User A
- offline guidance หายเมื่อ session verification สำเร็จ
- restart ขณะ online ยัง restore User A dataset เดิม
- ไม่มี login gate

### PASS

PASS เมื่อ online refresh + restart คง User A dataset และ offline-created data อยู่ครบ

### FAIL

- User dataset หาย/เปลี่ยนระหว่าง refresh
- `T4 CREATED OFFLINE` หายหลังกลับ online หรือ restart
- Account กลายเป็น Guest
- ต้อง sign in ใหม่ทั้งที่ session ยัง valid

**ผล Smoke 3:** [x] PASS

---

# Smoke 4 — Explicit logout ต้องเป็น Guest อย่างตั้งใจ และ User/Guest data ต้องแยกกัน

ครอบ requirement:

- explicit logout แยกจาก revoke/network failure
- logout confirmation ยังทำงาน
- logout ไม่ลบ User rows
- Guest มองไม่เห็น User rows
- sign in A กลับมาเห็น User rows เดิม
- Guest claim flow จาก Ticket 03 ยังไม่ถูก lifecycle refresh ของ Ticket 04 bypass

### เตรียม

1. network เปิด
2. User A active
3. Space เห็น `T4 USER A ONLY` และ `T4 CREATED OFFLINE`

## Part A — Cancel logout

1. เปิด Settings
2. กด `ออกจากระบบ`
3. ตรวจ dialog `ออกจากระบบ?`
4. กด `ยกเลิก`
5. กลับ Space

Expected:

- ยังเป็น User A
- `T4 USER A ONLY` และ `T4 CREATED OFFLINE` ยังเห็น
- session/dataset ไม่เปลี่ยน

## Part B — Confirm logout

1. เปิด Settings
2. กด `ออกจากระบบ`
3. ที่ dialog กด `ออกจากระบบ`
4. กลับ Space
5. เปิด Settings ดู Account row

Expected:

- active dataset เป็น Guest
- `T4 USER A ONLY` **ไม่เห็น**
- `T4 CREATED OFFLINE` **ไม่เห็น**
- Settings แสดง Guest ปกติ เช่น `Guest · เข้าสู่ระบบด้วย Google ได้ตามต้องการ`
- **ไม่แสดง** `ต้องเข้าสู่ระบบอีกครั้งเพื่อเข้าถึงข้อมูลของบัญชีเดิม` เพราะนี่คือ explicit logout ไม่ใช่ revoke

## Part C — Restart หลัง explicit logout

1. network ยังเปิด
2. Force stop ChronoShift
3. เปิดจาก launcher ใหม่
4. รอ Splash จบ
5. ตรวจ Space และ Settings

Expected:

- ยังเป็น Guest
- User markers ยังไม่เห็น
- ไม่เกิด revoked-session guidance
- ไม่ sign in A กลับมาเอง

## Part D — Sign in A กลับมาด้วย Guest dataset ชุดเดิม

1. ขณะ Guest active ตรวจว่าเห็น `T4 GUEST ONLY`
2. ตรวจว่า Guest ยัง **ไม่เห็น** `T4 USER A ONLY` และ `T4 CREATED OFFLINE`
3. ไป Settings → `บัญชี`
4. กด `เข้าสู่ระบบด้วย Google`
5. เลือก account A
6. รอ sign-in จบแล้วกลับ Space

Expected:

- **ต้องไม่ถาม claim ซ้ำ** สำหรับ `T4 GUEST ONLY` ชุดเดิม เพราะ User A เคยเลือก `ใช้บัญชีโดยไม่เชื่อมข้อมูล` ไปแล้วและ decision ถูก persist
- User A กลับมาเป็น active dataset
- `T4 USER A ONLY` และ `T4 CREATED OFFLINE` เห็น
- `T4 GUEST ONLY` ไม่เห็น
- Guest row ยังอยู่ใน local DB และ ownership ไม่ถูกเปลี่ยน
- User rows เดิมกลับมา แปลว่า logout ไม่ได้ลบ User local data

## Part E — Guest dataset เปลี่ยน ต้องถามใหม่

1. Sign out A อีกครั้งและยืนยันว่า Guest active
2. ขณะ Guest ให้สร้าง Project ใหม่ชื่อ **`T4 GUEST NEW`**
3. ตอนนี้ Guest ต้องเห็นทั้ง `T4 GUEST ONLY` และ `T4 GUEST NEW`
4. ไป Settings → `บัญชี`
5. กด `เข้าสู่ระบบด้วย Google`
6. เลือก account A
7. หลัง Google/Supabase sign-in สำเร็จ **ต้องเห็น** `เชื่อมข้อมูล Guest กับบัญชีนี้ไหม?` เพราะ Guest row set เปลี่ยนจากชุดที่ A เคย Decline
8. ก่อนตัดสินใจ active dataset ต้องยังเป็น Guest
9. กด **`ใช้บัญชีโดยไม่เชื่อมข้อมูล`**
10. กลับ Space

Expected:

- claim prompt ของ Guest ชุดใหม่ไม่ถูก Android lifecycle `resumed` ระหว่าง Google account chooser bypass
- หลัง Decline User A active
- `T4 USER A ONLY` และ `T4 CREATED OFFLINE` เห็น
- `T4 GUEST ONLY` และ `T4 GUEST NEW` ไม่เห็น
- Guest rows ทั้งสองยังเป็น Guest-owned rows

### PASS

PASS เมื่อ cancel ไม่เปลี่ยน state, confirm logout กลับ Guest แบบปกติ, restart ยังคง Guest, same declined Guest set ไม่ถามซ้ำ, และเมื่อ Guest set เปลี่ยนจึงถามใหม่ก่อนกลับ User A

### FAIL

- Cancel แล้ว owner เปลี่ยน
- explicit logout แสดง revoked guidance
- Guest เห็น User A rows
- logout/restart ลบ User rows
- sign in A ด้วย Guest set เดิมแล้ว claim prompt เปิดซ้ำ
- สร้าง `T4 GUEST NEW` แล้ว sign in A แต่ **ไม่ขึ้น claim prompt**
- หลัง Decline เห็น Guest/User rows ปนกัน
- sign in A แล้ว User rows เดิมไม่กลับมา

**ผล Smoke 4:** [x] PASS

---

# Smoke 5 — Repeated network transitions เมื่อ User A active และมี Guest rows ซ่อนอยู่

Smoke นี้ใช้ state ที่ได้จาก Smoke 4 Part E:

- User A active
- `T4 USER A ONLY` และ `T4 CREATED OFFLINE` ต้องเห็น
- `T4 GUEST ONLY` และ `T4 GUEST NEW` มีอยู่จริง แต่ต้องถูกซ่อนเพราะ active owner เป็น User A

นี่เป็นจุดที่เหมาะสมในการตรวจ negative assertion ของ Guest marker เพราะตอนนี้รู้แน่นอนว่า Guest row มีอยู่ในเครื่องจริง

### ขั้นตอน

ทำอย่างน้อย 2 รอบโดย **ไม่ force-stop process ระหว่างรอบ**:

1. เปิด Space
2. ยืนยันว่าเห็น `T4 USER A ONLY`
3. ยืนยันว่าเห็น `T4 CREATED OFFLINE`
4. ยืนยันว่า **ไม่เห็น `T4 GUEST ONLY` และ `T4 GUEST NEW`**
5. ปิด network ทั้งหมด
6. กด Home → กลับเข้า ChronoShift เพื่อ trigger resume refresh
7. ตรวจ marker ทั้งสามอีกครั้ง
8. เปิด Project/Task ของ User A หนึ่งรายการ
9. เปิด network กลับ
10. กด Home → กลับเข้า ChronoShiftอีกครั้ง
11. สลับ Space → Time → Sub → Space
12. ตรวจ marker ทั้งสามอีกครั้ง

### Expected result ทุก transition

- User A ยังคง active
- `T4 USER A ONLY` และ `T4 CREATED OFFLINE` ยังเห็น
- `T4 GUEST ONLY` และ `T4 GUEST NEW` **ต้องไม่เห็นขณะ User A active**
- ไม่มี Login gate
- ไม่มี route reset/หน้าว่างจาก auth refresh
- UI ยังตอบสนองได้
- ตอน offline อาจเห็น offline guidance
- หลัง online refresh สำเร็จ offline guidance หาย
- ห้ามมี Guest dataset โผล่แม้ชั่วคราวระหว่าง network off/on

### PASS / FAIL

PASS เมื่อครบอย่างน้อย 2 รอบโดยไม่มี owner switch, dataset leak หรือ forced login

อาการ `T4 GUEST ONLY` หรือ `T4 GUEST NEW` โผล่ขณะ User A active แม้เพียงชั่วคราวถือว่า FAIL

**ผล Smoke 5:** [x] PASS

---

# 3. Regression / fault-injection ที่ไม่ควรบังคับบน production-like device

## 3.1 Supabase HTTP 503 / Socket / Timeout ต้องไม่กลายเป็น revoke

Finding จาก code review: การจัด `AuthException` กว้างเกินไปเคยทำให้ transient Supabase server error เช่น 503 ถูกมองเป็น revoke และสลับ User → Guest ผิด spec

ไม่ต้องทำ Supabase project ให้ตอบ 503 และไม่ต้องเปลี่ยน `SUPABASE_URL` เป็น host ปลอม เพราะไม่ใช่การจำลอง session refresh ที่ valid อย่างปลอดภัย

Automated regression:

- `test/features/auth/data/supabase_auth_repository_test.dart`
  - `transient Supabase 503 does not revoke the cached User`
  - `socket failure during refresh keeps cached User offline`
  - `timeout during refresh keeps cached User offline`
- `test/features/auth/presentation/auth_cubit_test.dart`
  - `transient refresh failure keeps current User dataset active`
- `test/features/auth/presentation/offline_session_app_test.dart`
  - `offline cached User reaches Space without login gate and keeps dataset on transient refresh`

Manual Smoke 1–3 และ 5 เสริม persisted Android session, real lifecycle และ real network toggle

## 3.2 Resume ระหว่าง Google interactive sign-in ต้องไม่ bypass Guest claim

Regression ที่พบระหว่างเตรียม Smoke 04: Google account chooser ทำให้ Android app pause/resume ได้ ถ้า resume refresh แทรกระหว่าง `signingIn` อาจทำให้ interactive-sign-in state หายและข้าม Guest claim decision

Code behavior ที่ต้องรักษา:

- `AuthCubit.refreshSession()` ต้องไม่ refresh ระหว่าง `AuthActionStatus.signingIn`
- เมื่อ Guest rows มีอยู่และ Google sign-in A สำเร็จ ต้องยังเข้า Guest claim decision

Automated regression:

- `test/features/auth/presentation/auth_cubit_test.dart`
  - `resume refresh during interactive sign-in cannot bypass Guest claim decision`

Manual proof:

- Baseline Step C ต้องเห็น claim prompt เมื่อ A ยังไม่เคยตัดสินใจ Guest ชุดแรก
- Smoke 4 Part E ต้องเห็น claim prompt อีกครั้งหลังเพิ่ม `T4 GUEST NEW` ทำให้ Guest dataset เปลี่ยน

## 3.3 Confirmed invalid / revoked session

Finding จาก code review: `session_expired` และ `user_banned` ต้องเป็น confirmed unusable session ไม่ใช่ transient offline

ห้ามแก้ refresh token ใน app storage, ห้าม root/ADB เพื่อแก้ token และห้าม ban/delete production userเพื่อ smoke

Automated regression:

- `test/features/auth/data/supabase_auth_repository_test.dart`
  - `confirmed Auth rejection revokes local access and clears identity cache`
  - `confirmed session_expired refresh rejection revokes local access`
  - `confirmed user_banned refresh rejection revokes local access`
  - `Supabase signedOut event is exposed as confirmed revoke`
- `test/features/auth/presentation/auth_cubit_test.dart`
  - `confirmed revoke switches to Guest with re-auth guidance but keeps local User rows`
  - `restart after revoked state remains Guest`
- `test/features/auth/presentation/auth_widgets_test.dart`
  - `revoked session asks for sign-in again without SDK error text`

### Optional QA-only real revoke

ทำเฉพาะเมื่อ test Supabase project มี admin mechanism สำหรับ invalidate session ที่เตรียมไว้แล้ว

เริ่มหลัง Smoke 5 จะดีที่สุด เพราะตอนนั้นมีทั้ง User A rows และ Guest row จริง:

1. User A active
2. Space เห็น `T4 USER A ONLY` / `T4 CREATED OFFLINE`
3. Space ไม่เห็น `T4 GUEST ONLY`
4. ใช้ admin mechanism ของ **test project** invalidate session A จากภายนอก
5. กลับ Android → Home → เปิด ChronoShift เพื่อ trigger refresh
6. ตรวจ Space
7. เปิด Settings

Expected:

- active dataset เปลี่ยนเป็น Guest เฉพาะหลัง confirmed revoke
- `T4 GUEST ONLY` ต้องเห็น
- `T4 USER A ONLY` และ `T4 CREATED OFFLINE` ต้องไม่เห็น
- Settings แสดง `ต้องเข้าสู่ระบบอีกครั้งเพื่อเข้าถึงข้อมูลของบัญชีเดิม`
- UI ไม่มี raw SDK error
- User A local rows ยังอยู่ในเครื่อง

พิสูจน์ retention เพิ่มได้โดย sign in A อีกครั้ง; ถ้า Guest dataset ยังตรงกับชุดที่ A เคย Decline ระบบต้อง restore A โดยไม่ถามซ้ำ แล้ว User markers ต้องกลับมา

ถ้าไม่มี secure test-project admin flow ให้ลง **N/A — covered by automated tests**

## 3.4 Identity cache ต้องไม่เก็บ token เพิ่มเอง

ไม่ต้อง root/dump private app storage บน production-like device

Automated regression:

- `test/features/auth/data/auth_identity_cache_test.dart`
  - `persists only local identity metadata and restores it`
  - `clear removes cached identity without touching unrelated settings`

Supabase SDK เป็นเจ้าของ access/refresh token persistence ตาม `spec-auth.md`

## 3.5 Invalid domain state `offline(null)`

ไม่มี meaningful Android UI fault injection

`AppAuthSession.offline` รับ `AppAuthUser` non-null จึงสร้าง offline session ที่ไม่มี User ไม่ได้ผ่าน API ปกติ

---

# 4. Requirement-to-smoke coverage

| Ticket 04 requirement | Manual Android | Automated / หมายเหตุ |
|---|---|---|
| cached/offline แยกจาก revoked | Smoke 1–3; optional revoke | repository + cubit tests |
| offline cold start เปิด User dataset | Smoke 1 | `offline_session_app_test.dart` |
| timeout/DNS/transient refresh ไม่ demote | Smoke 2, 5 | Socket/Timeout/503 regression tests |
| online กลับมาแล้ว retry/refresh | Smoke 3, 5 | successful refresh tests |
| confirmed revoke → Guest | Optional QA-only | deterministic automated revoke tests |
| revoke ไม่ลบ User rows / Guest มองไม่เห็น | Optional QA-only | real-SQLite cubit test |
| friendly reauth UI / no raw SDK error | Optional QA-only | revoke widget test |
| explicit logout แยกจาก revoke | Smoke 4 | cubit/widget logout tests |
| explicit logout ไม่ลบ User rows | Smoke 4 | owner-scoped repository/cubit tests |
| Guest/User isolation บนเครื่องจริง | Smoke 4–5 | owner-scoped repository tests |
| Google resume ไม่ bypass Guest claim | Baseline Step C, Smoke 4 Part E | interactive-sign-in regression test |
| restart offline User | Smoke 1, 3 | restart offline/success tests |
| restart signed-out Guest | Smoke 4 Part C | explicit sign-out tests |
| no login gate / transient state ไม่เปลี่ยน dataset | Smoke 1–3, 5 | `offline_session_app_test.dart` |
| app ไม่ cache token เพิ่มเอง | ไม่บังคับ manual | identity-cache test |

---

# 5. เกณฑ์ PASS ของ Ticket 04 manual smoke

Manual smoke PASS เมื่อทั้งหมดนี้จริง:

- [x] Smoke 1 Offline cold start PASS
- [x] Smoke 2 Offline resume/transient refresh PASS
- [x] Smoke 3 Return online/successful refresh PASS
- [x] Smoke 4 Explicit logout + User/Guest isolation + sign-in claim regression PASS
- [x] Smoke 5 Repeated network transitions PASS
- [x] network failure ไม่ทำ User → Guest dataset switch
- [x] `T4 GUEST ONLY` ไม่โผล่ขณะ User A active
- [x] User A rows ไม่โผล่ขณะ Guest active
- [x] ไม่มี forced Login gate ตอน offline
- [x] local CRUD ใช้ได้ขณะ offline
- [x] UI ไม่แสดง raw SDK exception/error code
- [x] unsafe fault injection ลงเป็น automated proof หรือ N/A แทน

ถ้ามีข้อใด FAIL:

1. หยุด scenario นั้น
2. **อย่า Clear app data** ก่อนเก็บหลักฐาน
3. จด step ล่าสุด, network state, active account ที่ UI แสดง, marker ที่เห็น/หาย และข้อความบน UI
4. ถ้าใช้ debug run ให้เก็บ `[auth]` diagnostics แต่ห้ามเผยแพร่ token/key/client secret
5. ระบุว่า FAIL เกิดหลัง cold start, resume, network-off, network-on, Google sign-in หรือ explicit logout

---

# 6. บันทึกผลทดสอบ

| รายการ | ค่า |
|---|---|
| วันที่ทดสอบ | 2026-09-23 |
| Branch / HEAD / working tree | Ticket 04 working tree ก่อน commit |
| Flutter ผ่าน FVM | 3.44.0 |
| Device | |
| Android version | |
| App build/version | |
| Google account A | test-account-A |
| Network ที่ใช้ | |
| Smoke 1 Offline cold start | [x] PASS |
| Smoke 2 Offline resume/transient | [x] PASS |
| Smoke 3 Return online | [x] PASS |
| Smoke 4 Logout/isolation/claim regression | [x] PASS |
| Smoke 5 Repeated transitions | [x] PASS |
| Optional real revoke | [x] N/A — optional; covered by deterministic automated tests |
| 503/Socket/Timeout injection | automated coverage / manual N/A |
| session_expired/user_banned injection | automated coverage / manual N/A |
| token-cache inspection | automated coverage / manual N/A |
| ภาพ/Logcat/หมายเหตุ | |

**สถานะสุดท้าย:** [x] PASS
