# Ticket 06 — Android real-device smoke test

เอกสารนี้เป็น manual verification สำหรับ Ticket 06: accessibility, tester-build configuration และ real-device Auth verification โดยต้องใช้ **Android จริง + tester APK แบบ release mode ที่สร้างจาก distribution workflow จริง** เป็นหลักฐาน ไม่ใช้ debug build แทน tester-build OAuth verification

ผล automated review ล่าสุดผ่านแล้ว แต่ checklist นี้ยังต้องรันก่อนปิด Ticket เพราะ Google provider UI, signing certificate, tester-build build-time config, Android accessibility settings และพฤติกรรมจริงบนอุปกรณ์พิสูจน์จาก widget/unit test อย่างเดียวไม่ได้

## 1. Test record

กรอกก่อนเริ่มทุก run:

- วันที่ทดสอบ: 27 กันยายน 2026
- ผู้ทดสอบ:
- Device model:
- Android version:
- ChronoShift commit SHA:
- Firebase App Distribution tester build:
- Supabase project/environment:
- Google account A:
- Google account B (ถ้าทดสอบ multi-user เพิ่ม):
- Android display/font setting ตอนเริ่ม:
- ผลรวม: **PASS**
- หมายเหตุ/ลิงก์ screenshot หรือ screen recording:

ห้ามใส่ OAuth Client Secret, Supabase secret/service-role key, access token หรือ refresh tokenลงเอกสารผลทดสอบ

## 2. Prerequisites และ tester-build configuration

ต้องผ่านทั้งหมดก่อนเริ่ม Scenario 1

- [x] PASS — ใช้ APK จาก workflow `Deploy Android to Firebase App Distribution` ของ commit ที่กำลัง verify
- [x] PASS — workflow ผ่าน `Validate Auth build configuration`, `Build APK` และ `Upload to Firebase App Distribution`
- [x] PASS — GitHub Variable `SUPABASE_URL` ชี้ Supabase project/environment ที่ใช้ smoke
- [x] PASS — GitHub Secret `SUPABASE_PUBLISHABLE_KEY` เป็น client publishable/anon key; ต้องไม่ใช่ `service_role` หรือ `sb_secret_...`
- [x] PASS — GitHub Variable `GOOGLE_WEB_CLIENT_ID` เป็น Web OAuth Client ID คู่เดียวกับที่ตั้งใน Supabase Google provider
- [x] PASS — Supabase Authentication → Sign In / Providers → Google เปิดใช้งาน และ Web Client ID/Secret ถูกต้อง
- [x] PASS — Supabase callback URL ของ Google provider ถูกเพิ่มใน Google Web OAuth client's Authorized redirect URIs
- [x] PASS — รัน `cd android; .\gradlew.bat signingReport` และบันทึก SHA-1 ของ **variant/signing certificate ที่ tester APK นี้ใช้จริง**
- [x] PASS — Google Android OAuth client ใช้ package `com.chronoshift.chronoshifts` และ SHA-1 ของ tester APK ข้างต้น
- [x] PASS — Android device มี Google Play services ใช้งานได้และมี Google account สำหรับทดสอบ
- [x] PASS — ผู้ทดสอบเข้าถึง Supabase Authentication → Users เพื่อยืนยัน identity หลัง sign-in
- [x] PASS — จด baseline accessibility settings ก่อนเปลี่ยน Text size / TalkBack / Remove animations เพื่อคืนค่าได้หลังจบ

> หมายเหตุ signing: ณ Ticket นี้ tester APK แบบ release mode ของ repo ยังใช้ debug signing config ดังนั้น SHA-1 ต้องตรวจจาก artifact/variant ที่แจกจริงทุกครั้ง ห้ามเดาจากคำว่า "release" และหากภายหลังเปลี่ยน signing key สำหรับ tester build ต้องอัปเดต Google Android OAuth client ให้ตรงก่อน verification รอบใหม่

### PASS / FAIL ของ prerequisites

**PASS:** ทุกข้อข้างบนตรวจสอบได้ และ APK ที่ติดตั้งมาจาก workflow/config/signing ชุดเดียวกับที่ต้องการ Ticket 06 verification

**FAIL:** ใช้ debug APK, config ขาด, Google/Supabase client ไม่ตรงกัน, SHA-1 ไม่ตรง, หรือไม่สามารถระบุ artifact/commit ที่กำลังทดสอบได้ ให้หยุดก่อน Scenario 1 เพราะผล OAuth จะตีความไม่ได้

---

## 3. Scenario 1 — Fresh install ต้องเข้า Guest โดยไม่บังคับ Login — [x] PASS

### เตรียมข้อมูล

1. ถ้ามีข้อมูลที่ต้องเก็บ ให้สำรองก่อน เพราะขั้นตอนนี้ล้าง app data
2. Android Settings → Apps → ChronoShift → Storage → Clear storage/data หรือ uninstall แล้วติดตั้ง tester APK ใหม่
3. เปิด Wi-Fi/mobile data ตามปกติ
4. ตั้ง Text size กลับค่าปกติ และปิด TalkBack ชั่วคราว

### ขั้นตอน

1. เปิด ChronoShift
2. รอ Splash จบ
3. สังเกตหน้าที่เปิดหลัง startup
4. เข้า Settings
5. เปิด Account/บัญชี

### Expected

- เข้า Space ได้โดยไม่เจอ login gate
- ใช้งานในสถานะ Guest
- Account แสดงสถานะยังไม่ได้เข้าสู่ระบบและมีปุ่ม `เข้าสู่ระบบด้วย Google`
- การเปิด Account เป็น action จาก Settings ไม่ใช่สิ่งที่ถูกบังคับตอน startup

### PASS / FAIL

**PASS:** ทุก Expected เกิดขึ้นและไม่มี crash/ค้าง

**FAIL:** startup บังคับ login, เปิด Account เอง, Guest เข้า Space ไม่ได้, หรือเกิด auth/config error ทั้งที่ยังไม่ได้ sign-in

---

## 4. Scenario 2 — สร้าง Guest dataset สำหรับ claim/decline/isolation — [x] PASS

### เตรียมข้อมูล

ต่อจาก Scenario 1 และยังต้องเป็น Guest

### ขั้นตอน

1. สร้าง Project ชื่อ `SMOKE-GUEST-PROJECT`
2. ใน Project นั้นสร้าง Task ชื่อ `SMOKE-GUEST-TASK`
3. ถ้า UI ปัจจุบันเปิดให้สร้าง Event/Subscription ได้สะดวก ให้สร้าง `SMOKE-GUEST-EVENT` และ `SMOKE-GUEST-SUB` ด้วย เพื่อเพิ่มหลักฐาน ownership ครบ entity
4. กลับ Space และยืนยันว่า Guest data ที่สร้างยังเห็นอยู่
5. ปิดแอปจาก recent apps แล้วเปิดใหม่หนึ่งครั้ง
6. ยืนยัน Guest data ยังอยู่

### Expected

- Guest สร้าง/อ่าน local data ได้ตามปกติ
- restart ไม่ทำให้ Guest data หาย
- ยังไม่มี account requirement

### PASS / FAIL

**PASS:** Guest data อยู่ครบและแอปยังเป็น Guest

**FAIL:** data หาย, ownership เปลี่ยนเอง หรือถูกบังคับ sign-in

---

## 5. Scenario 3 — Cancel Google chooser ต้องไม่มี side effect และ retry ได้ — [x] PASS

### เตรียมข้อมูล

ต้องมี `SMOKE-GUEST-PROJECT` จาก Scenario 2 และยังเป็น Guest

### ขั้นตอน

1. Settings → Account
2. แตะ `เข้าสู่ระบบด้วย Google`
3. เมื่อ Google account chooser เปิด ให้กด Back/Cancel โดย **ไม่เลือก account**
4. กลับมาที่ ChronoShift
5. ตรวจข้อความ feedback
6. ปิด Account แล้วกลับ Space
7. ตรวจว่า `SMOKE-GUEST-PROJECT` และ Guest data ยังเห็นอยู่
8. เปิด Account อีกครั้ง
9. แตะ `เข้าสู่ระบบด้วย Google` อีกครั้ง

### Expected

- cancel กลับเข้า Account/Login ได้ ไม่ crash
- มี feedback ว่าการเข้าสู่ระบบถูกยกเลิก
- identity/ownership ยังเป็น Guest
- Guest data ไม่หายและไม่ถูก claim
- ปุ่ม sign-in ยังใช้งานได้ และครั้งที่สองเปิด Google flow ได้อีก

### PASS / FAIL

**PASS:** cancel ไม่มี ownership side effect และ retry ได้ทันที

**FAIL:** กลายเป็น User, Guest data หาย/ถูกย้าย, ปุ่มค้าง busy/disabled, หรือ Google flow เปิดซ้ำไม่ได้

---

## 6. Scenario 4 — Tester-build Google OAuth + Supabase identity จริง — [x] PASS

นี่คือ acceptance ที่ automated test แทนไม่ได้ และเป็น checkbox Google OAuth/Supabase บน tester build ที่ยังเปิดอยู่ใน Ticket

### เตรียมข้อมูล

1. ต่อจาก Scenario 3 เพื่อให้มี Guest data รอ claim decision
2. เปิด network
3. ใช้ Google account A ที่ผู้ทดสอบควบคุมได้
4. เปิด Supabase Dashboard → Authentication → Users ไว้สำหรับตรวจหลัง sign-in

### ขั้นตอน

1. Settings → Account → `เข้าสู่ระบบด้วย Google`
2. เลือก Google account A
3. ทำ Google consent ให้จบถ้ามี
4. รอ ChronoShift กลับมาด้านหน้า
5. ตรวจ Account/profile
6. ที่ Supabase Dashboard refresh Authentication → Users
7. หา user ที่ email ตรงกับ account A

### Expected

- account chooser/Google flow เปิดจาก **tester APK แบบ release mode** จริง
- ไม่มี `ApiException: 10`, redirect mismatch, invalid client หรือ config error
- Supabase สร้าง/คืน User identity จริง และมี Google identity
- Account แสดง email ของ account A และ display name/avatar เมื่อ provider มีข้อมูล
- profile เป็น read-only ตาม scope
- เพราะมี Guest data แอปต้องเข้าสู่ claim decision ก่อนสลับ ownership อย่างเงียบ ๆ

### PASS / FAIL

**PASS:** tester-build OAuth จบครบ, Supabase User ถูกต้อง และมี claim decision

**FAIL:** ใช้ได้เฉพาะ debug build, chooser ไม่เปิด, OAuth/redirect/SHA-1 error, Supabase ไม่มี user, account ใน UI ไม่ตรง account ที่เลือก หรือ Guest data ถูก claim โดยไม่มีคำถาม

---

## 7. Scenario 5A — Decline claim ต้องแยก Guest กับ User dataset — [x] PASS

> ทำ 5A ก่อน 5B เพราะ decline เก็บ Guest data ไว้ ทำให้พิสูจน์ isolation/logout ได้ง่าย ถ้าจะทดสอบ 5B claim หลังจากนั้น ให้สร้าง Guest data ชุดใหม่ตามขั้นเตรียมของ 5B

### เตรียมข้อมูล

ต้องอยู่ที่ claim prompt หลัง Scenario 4 และ Guest data ยังมี `SMOKE-GUEST-PROJECT`

### ขั้นตอน

1. ตรวจ claim prompt ว่าระบุ account A ที่กำลังจะใช้
2. ตรวจว่ามีทั้ง `เชื่อมข้อมูล Guest` และ `ใช้บัญชีโดยไม่เชื่อมข้อมูล`
3. เลือก `ใช้บัญชีโดยไม่เชื่อมข้อมูล`
4. เข้า Space
5. หา `SMOKE-GUEST-PROJECT`
6. สร้าง Project ฝั่ง User ชื่อ `SMOKE-USER-A-PROJECT`

### Expected

- หลัง decline active identity เป็น User A
- `SMOKE-GUEST-PROJECT` **ไม่ปรากฏ** ใน User dataset
- Guest rows ไม่ถูกลบหรือ claim
- `SMOKE-USER-A-PROJECT` เห็นใน User A

### PASS / FAIL

**PASS:** Guest/User แยกกันชัด ไม่มีข้อมูลผสม

**FAIL:** Guest project โผล่ใน User A, Guest data ถูกลบ/ย้าย หรือ User project ถูก stamp เป็น Guest

---

## 8. Scenario 6 — Session restore หลังปิดแอป — [x] PASS

### เตรียมข้อมูล

ต่อจาก 5A ต้อง signed in เป็น User A และเห็น `SMOKE-USER-A-PROJECT`

### ขั้นตอน

1. ปัด ChronoShift ออกจาก recent apps
2. รอ 5–10 วินาที
3. เปิด ChronoShift ใหม่
4. รอ Splash จบ
5. ตรวจ Space
6. Settings → Account

### Expected

- ไม่ต้อง sign-in ใหม่
- active identity ยังเป็น User A
- เห็น `SMOKE-USER-A-PROJECT`
- ไม่เห็น `SMOKE-GUEST-PROJECT`
- Account แสดง account A

### PASS / FAIL

**PASS:** cached session restore ถูก identity และ dataset

**FAIL:** กลับ Guest ทั้งที่ session ยัง valid, ขอ login ใหม่โดยไม่มีเหตุ, เห็น Guest/User dataset ผสม หรือ user profile ผิด account

---

## 9. Scenario 7 — Offline reopen ต้องรักษา established User dataset — [x] PASS

### เตรียมข้อมูล

1. จาก Scenario 6 ยืนยันก่อนว่า online และ signed in User A
2. จำชื่อ `SMOKE-USER-A-PROJECT`
3. ปิดแอปให้หมด

### ขั้นตอน

1. เปิด Airplane mode หรือปิดทั้ง Wi-Fi และ mobile data
2. เปิด ChronoShift
3. รอ startup
4. เข้า Space
5. เปิด Settings → Account
6. ลองเปิด/ดู local User data โดยไม่ทำ provider sign-in ใหม่

### Expected

- temporary offline ไม่ demote User A เป็น Guest
- `SMOKE-USER-A-PROJECT` ยังใช้งานได้
- `SMOKE-GUEST-PROJECT` ไม่รั่วเข้ามา
- Account ยังระบุ User A และแสดง offline/local-usage guidance ตาม UI
- ไม่ crash เพราะ refresh network failure

### PASS / FAIL

**PASS:** local identity/dataset ของ User A คงอยู่ตลอด offline reopen

**FAIL:** สลับ Guest เพราะไม่มี network, User dataหายจาก view, Guest dataโผล่, หรือ startup ใช้งานไม่ได้

หลังจบให้เปิด network กลับ

---

## 10. Scenario 8 — Logout confirmation, Guest restore และ same-user return — [x] PASS

### เตรียมข้อมูล

ต้องกลับ online และ signed in User A

### ขั้นตอน

1. Settings → Account/ส่วนบัญชี
2. แตะ `ออกจากระบบ`
3. เมื่อ dialog `ออกจากระบบ?` เปิด ให้กด `ยกเลิก`
4. ตรวจว่ายังเห็น profile User A และ `SMOKE-USER-A-PROJECT`
5. แตะ `ออกจากระบบ` อีกครั้ง
6. คราวนี้ยืนยัน `ออกจากระบบ`
7. กลับ Space
8. ตรวจ dataset
9. Settings → Account → sign in Google account A เดิมอีกครั้ง
10. ถ้ามี claim prompt จาก Guest data เดิมที่เคย decline และ fingerprint ไม่เปลี่ยน แอปอาจไม่ถามซ้ำตาม implementation; ให้เดิน flow จน User A active
11. กลับ Space และตรวจ dataset อีกครั้ง

### Expected

- cancel confirmation ไม่เรียก logout และไม่เปลี่ยน dataset
- confirm logout กลับ Guest
- หลัง logout เห็น `SMOKE-GUEST-PROJECT` และไม่เห็น `SMOKE-USER-A-PROJECT`
- local User rows ไม่ถูกลบ
- sign in account A เดิมแล้ว `SMOKE-USER-A-PROJECT` กลับมา
- ขณะ User A active ไม่เห็น Guest rows

### PASS / FAIL

**PASS:** confirmation ป้องกัน accidental logout และ dataset สลับ Guest ↔ User A ได้โดยไม่ลบ/รั่ว

**FAIL:** cancel แล้วยัง logout, logout ลบ User data, Guest เห็น User rows หรือ login account เดิมแล้ว User data ไม่กลับมา

---

## 11. Scenario 5B — Claim Guest data จริงและครบชุด — [x] PASS

ทำเป็น run แยกจาก 5A–8 เพื่อไม่ทำลายหลักฐาน Guest dataset ที่ต้องใช้พิสูจน์ decline/logout

### เตรียมข้อมูล

1. logout ให้กลับ Guest
2. ถ้า `SMOKE-GUEST-PROJECT` ยังอยู่จาก 5A ให้สร้าง Guest data เพิ่มอย่างน้อยหนึ่งชุดใหม่ เช่น `SMOKE-CLAIM-PROJECT` + `SMOKE-CLAIM-TASK`
3. เพื่อให้ claim prompt ถูกเสนออีกครั้งหลังเคย decline fingerprint เดิม ต้องทำให้ Guest dataset เปลี่ยนจริงด้วยการเพิ่มข้อมูลใหม่
4. เปิด network
5. sign in account A

### ขั้นตอน

1. ที่ claim prompt ตรวจชื่อ/email ของ target User
2. ก่อนกด claim ยืนยันว่ามีจำนวน Guest data ตามที่ UI แสดง
3. แตะ `เชื่อมข้อมูล Guest`
4. รอจน flow จบ
5. เข้า Space
6. ตรวจ `SMOKE-CLAIM-PROJECT` และ task/ข้อมูล Guest ที่เตรียมไว้
7. logout กลับ Guest
8. ตรวจข้อมูลที่เพิ่ง claim
9. sign in account A เดิมอีกครั้ง
10. ตรวจข้อมูลอีกครั้ง

### Expected

- claim เกิดหลัง explicit confirmation เท่านั้น
- Guest-owned rows ที่ claim ถูกย้ายเข้า User A ครบ ไม่ใช่บางส่วน
- relationships เช่น Task → Project ยังใช้งานได้
- หลัง logout ข้อมูลที่ claim แล้ว **ไม่อยู่ใน Guest dataset**
- login User A กลับมาแล้วข้อมูลที่ claim ปรากฏอีก
- User rows เดิมไม่ถูกทำลาย

### PASS / FAIL

**PASS:** claim มีลักษณะ all-or-nothing ที่สังเกตได้จาก UI และ ownership หลัง logout/login ถูกต้อง

**FAIL:** partial data, relationship เสีย, claimed data ยังโผล่เป็น Guest, User dataเดิมหาย หรือมี silent claim

> การบังคับ database transaction ให้ fail กลาง claim ไม่ควรทำบน production/tester device ด้วยการแก้ฐานข้อมูลหรือ kill processแบบสุ่ม เพราะผลไม่ deterministic และเสี่ยงทำข้อมูลทดสอบเสีย การ rollback/Guest-remains-active เมื่อ claim fail ให้ถือ automated repository/cubit regression tests เป็นหลักฐานแทน

---

## 12. Scenario 9 — Text scale 1.0 และ 1.3 regression บน Android จริง — [x] PASS

Scenario นี้ต้องรันจริงเพราะ code review เคยพบว่า test helper 1.3x ถูก `MediaQuery` ภายในทับ ทำให้ test ชื่อ 1.3x อาจไม่ได้ใช้ scale จริง แม้ regression test ถูกแก้แล้ว real-device check ยังเป็น Ticket 06 verification blocker

### เตรียมข้อมูล

1. ต้องสามารถเข้าได้ทั้ง Guest Account และ signed-in User Account
2. Android Settings → Display/Accessibility → Font size/Text size
3. ถ้า Android แสดงเป็น slider แทนตัวเลข ให้เลือกค่าปกติสำหรับรอบ 1.0 และค่าประมาณ 130%/Large ที่ใกล้ 1.3 สำหรับรอบใหญ่ พร้อมบันทึก setting ที่ใช้

### ขั้นตอนรอบ 1.0

1. ตั้ง font/text size ปกติ
2. เปิด Guest Account
3. ตรวจ sign-in และ back
4. sign in ให้เกิด claim prompt และตรวจ claim/decline
5. เข้า signed-in Settings
6. เปิด logout confirmation

### ขั้นตอนรอบ 1.3

ทำข้อ 1–6 ซ้ำหลังตั้ง text size ประมาณ 1.3/Large

### Expected ทั้งสองรอบ

- ไม่มี RenderFlex overflow stripe, clipped text, label ซ้อน หรือปุ่มหลุดจอ
- sign-in/back/claim/decline/logout/cancel/confirm ยังกดได้
- ข้อความสำคัญอ่านได้ ไม่ถูกตัดจนความหมายหาย
- logout dialog ใช้งานได้ที่ 1.3 เช่นเดียวกับ Account/claim

### PASS / FAIL

**PASS:** ทุก Auth surface ที่ระบุใช้งานได้ทั้ง normal และ 1.3/Large

**FAIL:** overflow/clipping ที่ทำให้ข้อมูลหรือ action ใช้ไม่ได้แม้เพียง surface เดียว

หลังจบคืน Text size ตาม baseline

---

## 13. Scenario 10 — TalkBack semantics และ tap targets — [x] PASS

### เตรียมข้อมูล

1. เปิด Android TalkBack
2. ใช้ทั้ง Guest state และ signed-in/claim state ตาม action ที่ต้องตรวจ
3. ถ้าไม่คุ้น TalkBack ให้ใช้ swipe right/left เพื่อเลื่อน focus และ double-tap เพื่อ activate

### ขั้นตอน

ให้เลื่อน focus ผ่านและ activate อย่างน้อย:
1. Back ใน Account
2. `เข้าสู่ระบบด้วย Google`
3. retry เมื่อมี retry control ที่เกิดจาก flow ปกติ
4. `เชื่อมข้อมูล Guest`
5. `ใช้บัญชีโดยไม่เชื่อมข้อมูล`
6. `ออกจากระบบ`
7. dialog `ยกเลิก`
8. dialog confirm `ออกจากระบบ`
9. profile avatar/fallback

### Expected

- TalkBack อ่านแต่ละ action เป็น control ที่มีชื่อสื่อความหมาย ไม่ใช่ unlabeled container
- focus แตะ/activate ได้โดยไม่ต้องเล็งข้อความขนาดเล็ก
- label ไม่ถูกอ่านซ้ำแบบสับสนจาก semantics ซ้อน
- avatar/fallback ถูกประกาศเป็นรูปบัญชีพร้อมชื่อที่มีความหมาย
- feedback ที่เกิดจาก cancel/error ถูกประกาศในลักษณะที่ผู้ใช้ screen reader รับรู้ได้

### PASS / FAIL

**PASS:** controls ที่ Ticket ระบุทั้งหมดค้นหาและใช้งานผ่าน TalkBack ได้

**FAIL:** control ไม่มี label, focus เข้าไม่ได้, label ผิด action, ต้องปิด TalkBack เพื่อทำ flow ต่อ หรือ feedback สำคัญไม่ถูกรับรู้

---

## 14. Scenario 11 — Reduced motion / Remove animations — [x] PASS

### เตรียมข้อมูล

1. Android Settings → Accessibility → Color and motion/Remove animations หรือชื่อเทียบเท่าของอุปกรณ์
2. เปิด Reduce/Remove animations
3. เริ่มจาก Guest state

### ขั้นตอน

1. เปิด Settings → Account
2. เปิด/ปิด Account
3. เริ่ม Google sign-in แล้ว cancel หนึ่งครั้ง
4. sign in สำเร็จ
5. เปิด/ปิด claim prompt ถ้ามี
6. เปิด logout confirmation และ cancel

### Expected

- Auth flow ทุกจุดยังเข้าถึงได้
- ไม่มี transition/animation ที่เป็นเงื่อนไขจำเป็นต่อการเห็นหรือกด action
- การลด motion ไม่ทำให้ sheet/dialog ค้าง, invisible หรือ focus ใช้งานไม่ได้

### PASS / FAIL

**PASS:** flow ใช้งานได้ครบโดยไม่พึ่ง nonessential animation

**FAIL:** action หาย/ค้าง, ต้องเปิด animation เพื่อดำเนิน flow หรือ reduced-motion setting ถูกละเลยในลักษณะที่เป็น accessibility blocker

หลังจบคืน setting ตาม baseline

---

## 15. Scenario 12 — Profile/avatar fallback — [x] PASS / manual N/A allowed for injected broken-avatar state

### สิ่งที่ควรทดสอบ manual

ถ้า Google account ที่ใช้จริง **ไม่มี avatar** หรือสามารถใช้ account ทดสอบที่ไม่มีรูปได้โดยไม่ดัดแปลง production data:

1. sign in account นั้น
2. เปิด Account
3. ตรวจ fallback initial/avatar
4. เปิด TalkBack แล้ว focus avatar

### Expected

- layout ไม่แตกเมื่อไม่มีรูป
- fallback มีขนาด/ตำแหน่งปกติ
- TalkBack ระบุว่าเป็นรูปบัญชีพร้อมชื่อที่เหมาะสม

### Fault injection ที่ไม่ควรบังคับบน production/tester device

ไม่ต้องแก้ provider metadata, MITM image request, เปลี่ยน URL ในฐานข้อมูล หรือทำ network interception เพียงเพื่อสร้าง broken-avatar URL

กรณี broken/empty avatar และ semantics ให้ automated test `signed-in Account UI renders read-only profile fallback` ใน `test/features/auth/presentation/auth_widgets_test.dart` เป็นหลักฐาน deterministic แทน ส่วน manual มีหน้าที่ตรวจ fallback จริงเมื่อ state เกิดได้ตามธรรมชาติ

---

## 16. Fault/error scenarios ที่ automated test รับผิดชอบแทน — manual N/A / automated-only PASS

กรณีต่อไปนี้ **ไม่ควรบังคับด้วยการทำลาย state บน production/tester device**:

- claim inspection/database failure
- claim transaction failureกลางทาง
- sign-out repository failureแบบเจาะจง
- confirmed revoked-session eventที่ต้องปลอม SDK event
- malformed provider/avatar metadata ที่ต้องแก้ backend หรือ intercept request

หลักฐาน automated ที่เกี่ยวข้อง:

- `claim inspection error exposes accessible retry control` — error state ยังเป็น Guest และมี retry control
- claim/ownership repository tests ใน suite — transaction/ownership integrity และ rollback
- `sign-out failure keeps user dataset and shows feedback` — logout failure ไม่สลับ dataset ผิด
- `revoked session asks for sign-in again without SDK error text` — confirmed revocation demote อย่างปลอดภัยและไม่โชว์ raw SDK error
- `signed-in Account UI renders read-only profile fallback` — avatar fallback + semantics
- `sign-in network error is announced and remains retryable` — exception path มี live-region feedback, Guest ไม่เปลี่ยน และ retry ได้
- `cancelled Google flow shows feedback and stays Guest` — cancellation semantics/ownership
- `signed-in settings and logout dialog do not overflow at 1.3x` และ `Auth controls remain readable and accessible at 1.3x text` — deterministic layout regression หลังแก้ MediaQuery helper

### Network failure ที่ยังควร manual

การปิด networkแล้ว **reopen cached signed-in session** ใน Scenario 7 ยังต้อง manual เพราะพิสูจน์ Android/Supabase persistence และ tester-build behavior จริง

ส่วนการพยายามสร้าง network failure "ระหว่างเสี้ยววินาทีของ Google token exchange" ไม่ต้องเป็น mandatory manual step เพราะ timing ไม่ deterministic; automated `sign-in network error is announced and remains retryable` รับผิดชอบ failure-state behavior แทน

---

## 17. Final Ticket 06 verification

ผล verification วันที่ 27 กันยายน 2026:

- [x] PASS — Prerequisites/tester-build config ผ่าน
- [x] PASS — Scenario 1 Guest-first startup ผ่าน
- [x] PASS — Scenario 2 Guest data preparation/persistence ผ่าน
- [x] PASS — Scenario 3 Google cancel + retry ผ่าน
- [x] PASS — Scenario 4 tester-build Google OAuth + Supabase identity ผ่าน
- [x] PASS — Scenario 5A decline/isolation ผ่าน
- [x] PASS — Scenario 6 session restore ผ่าน
- [x] PASS — Scenario 7 offline reopen ผ่าน
- [x] PASS — Scenario 8 logout confirmation + Guest restore + same-user return ผ่าน
- [x] PASS — Scenario 5B explicit claim ผ่านใน run ที่แยกไว้
- [x] PASS — Scenario 9 text scale normal + 1.3/Large ผ่าน
- [x] PASS — Scenario 10 TalkBack semantics ผ่าน
- [x] PASS — Scenario 11 reduced motion ผ่าน
- [x] PASS — Scenario 12 avatar fallback ผ่านสำหรับ state ที่เกิดตามธรรมชาติ; injected broken-avatar state = manual N/A และใช้ automated regression ตามข้อกำหนดด้านบน
- [x] PASS — ไม่มี cross-owner data leakage, silent claim, data loss, crash หรือ accessibility blocker

**Ticket 06 manual smoke = PASS** ก็ต่อเมื่อ mandatory manual scenarios ข้างบนผ่านทั้งหมด และ fault-injection-only cases มี automated evidence ผ่านตามที่ระบุ

## 18. Out of scope

Ticket นี้ไม่ใช้ smoke checklist นี้เพื่อรับรอง:

- remote application-data Sync/RLS rollout
- Delete Account
- Google Auth บน iOS/Web/macOS/Windows
- Terms/Privacy destinations จริง

สิ่งเหล่านี้ยังเป็น follow-up scope ตาม `docs/spec-auth.md`
