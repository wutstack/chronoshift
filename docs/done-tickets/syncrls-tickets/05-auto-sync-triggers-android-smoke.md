# Ticket 05 — Android manual smoke: Auto-sync triggers

เอกสารนี้ใช้ตรวจ Ticket 05 บน Android จริงหลัง automated verification ผ่านแล้ว ขอบเขตคือ **ตัวกระตุ้น sync อัตโนมัติ**: เปิดแอปหลัง identity resolve, หลัง sign-in/claim decision, resume และหลัง local write แบบ debounce โดย Guest ต้องไม่ auto-sync, cached offline session ต้องรอเงียบ ๆ และการเปลี่ยน identity ต้องไม่ทำให้ push ใต้ owner ผิด

Manual smoke นี้ต่อยอดจาก Ticket 03/04 ซึ่งพิสูจน์ real Google/Supabase และ sync ทั้งสี่ตารางแล้ว จึงเน้นว่า trigger เกิดเองบน lifecycle จริงของ Android และข้อมูลเดินทางจริงโดยไม่ต้องกด `ซิงก์ตอนนี้`.

## 1. Prerequisites / configuration

ใช้ Android จริง **2 เครื่อง (A และ B)** เป็นหลัก เพื่อให้เห็นว่า auto-sync ของ A ขึ้น cloud และการเปิด/resume B ดึงลงจริง ถ้ามีเครื่องเดียว ใช้ Android จริง + Android tester/emulator ที่เป็น installation/storage แยกกันได้ แต่ lifecycle scenario ต้องทำบนเครื่องจริงอย่างน้อย A

ต้องมี:

- Supabase project ที่ deploy schema/RLS/LWW ของ Ticket 02 และใช้ remote เดียวกับที่ Ticket 03/04 smoke ผ่าน
- Google provider ใน Supabase ใช้งานได้ และ Android OAuth config ของ build นี้ถูกต้อง
- Google account เดียวกันสำหรับ User A บน A/B; ถ้าจะทำ identity-switch regression ให้มี User B อีกบัญชี
- network ที่เปิด/ปิดได้บน Android
- build จาก working tree ของ Ticket 05 พร้อม config จริง: `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` (หรือ legacy `SUPABASE_ANON_KEY`) และ `GOOGLE_WEB_CLIENT_ID`
- Web OAuth Client Secret อยู่เฉพาะ Supabase provider; **ห้าม**ใส่ใน APK, source หรือ dart-define
- Android OAuth client ต้องตรง package/signing SHA ของ build ตาม setup ที่ใช้ผ่าน Ticket Auth smoke แล้ว
- ปิดการ optimize/force-stop ที่ผิดธรรมชาติระหว่าง scenario ยกเว้นขั้นตอนระบุให้ปิดแอปเอง

ตัวอย่าง local tester build:

```text
fvm flutter run --dart-define=SUPABASE_URL=<url> --dart-define=SUPABASE_PUBLISHABLE_KEY=<key> --dart-define=GOOGLE_WEB_CLIENT_ID=<web-client-id>
```

ก่อนเริ่ม ให้ยืนยันว่า manual `ซิงก์ตอนนี้` ของ Ticket 03/04 ยังใช้ได้บน A/B เพราะ checklist นี้ใช้ manual sync **เฉพาะตอนเตรียม baseline/ตรวจ cloud** ไม่ใช้แทน trigger ที่กำลังทดสอบ

## 2. กติกาเตรียมข้อมูลและวิธีสังเกต auto-sync

ใช้ชื่อไม่ซ้ำ เช่น `T05-S1-START`, `T05-S3-RESUME`, `T05-S4-WRITE`. ก่อนแต่ละ scenario ลบ/เปลี่ยนชื่อข้อมูลจากรอบก่อน หรือใช้ชื่อใหม่เสมอ

เมื่อ scenario บอกว่า **ห้ามกดซิงก์ตอนนี้** หมายถึงห้ามกด manual sync บนเครื่องที่กำลังพิสูจน์ trigger จนกว่าจะถึงขั้นตรวจผล เพราะจะทำให้แยกไม่ได้ว่า auto-trigger ทำงานหรือ manual trigger ทำงาน

วิธีตรวจผลที่น่าเชื่อถือ:
1. สร้าง/แก้ข้อมูลบนเครื่องต้นทางตาม scenario
2. รอ trigger ตามที่ระบุโดยไม่กด manual sync
3. บนเครื่องปลายทางใช้ manual `ซิงก์ตอนนี้` ได้เมื่อขั้นตอนระบุ เพื่อ pull cloud state มาตรวจ
4. ถ้าข้อมูลมาถึงปลายทาง แปลว่าต้นทางได้ push ขึ้น cloud แล้วจริง

สำหรับ write debounce ให้รอ **อย่างน้อย 4–5 วินาทีหลัง write ครั้งสุดท้าย** ก่อนตรวจอีกเครื่อง เพื่อเผื่อ scheduler/UI; implementation ใช้ debounce 3 วินาทีและ automated test พิสูจน์ boundary แบบ fake time แล้ว

## 3. Scenario 1 — App start หลัง identity resolve ต้อง auto-sync และ Splash ไม่ช้าลง

**Requirement:** เปิดแอปแล้ว sync หลัง identity resolve โดยไม่ทำให้ Splash ช้าลง

### เตรียม

1. A และ B sign in เป็น User A และ online
2. บน B สร้าง Project `T05-S1-START` แล้วกด `ซิงก์ตอนนี้` รอ successful sync
3. บน A ยังต้องไม่เห็น `T05-S1-START`; ถ้าเห็นจาก trigger อื่น ให้ใช้ชื่อใหม่และเตรียม baseline ใหม่
4. ปิด ChronoShift บน A จาก recent apps แล้วรอสักครู่ โดย **ไม่ clear app data / ไม่ logout** เพื่อให้ cached User session ยังอยู่

### ขั้นตอน Android A

1. เปิด ChronoShift จาก launcher
2. สังเกต Splash ตั้งแต่เปิดจนเข้า Space
3. **อย่ากด `ซิงก์ตอนนี้`**
4. หลังเข้า Space รอให้ auto-sync จบตามธรรมชาติ
5. เปิดรายการ Project

### Expected

- Splash/การเข้า shell ยังทำงานตามปกติ ไม่ค้างรอ network sync
- แอปเปิดเป็น User A ตาม cached identity
- `T05-S1-START` ปรากฏบน A หลัง startup auto-sync โดยไม่กด manual sync
- ไม่มี duplicate และไม่มี logout/เด้ง Guest

**PASS:** เข้าแอปตามปกติและข้อมูล cloud ใหม่มาถึง A ด้วย startup trigger โดยไม่กด manual sync  
**FAIL:** Splash ค้างรอ sync, ต้องกด manual sync จึงเห็นข้อมูล, logout/Guest ผิดจังหวะ, crash หรือข้อมูลไม่มาเมื่อ network ปกติ

- [x] Scenario 1 PASS

## 4. Scenario 2 — Sign-in ต้อง sync หลัง claim decision ไม่ใช่ก่อน

**Requirement:** successful sign-in trigger ต้องเกิดหลังการตัดสินใจ claim Guest data

### เตรียม

1. B sign in User A, สร้าง Project `T05-S2-CLOUD`, manual sync ให้ขึ้น cloud แล้ว logout/ปิด B
2. A logout เป็น Guest
3. A สร้าง Guest Project `T05-S2-GUEST`
4. ตรวจว่า Guest ยังเห็นรายการนี้
5. ต้อง online ตอนเริ่ม sign-in

### ขั้นตอน Android A — ทาง Decline

1. เปิด Settings → Account → sign in with Google เป็น User A
2. เมื่อมี prompt เรื่อง Guest data ให้ **อย่าเลือกทันที**; สังเกตว่า flow ยังรอ decision และอย่ากด manual sync
3. เลือก **ไม่ claim / เก็บ Guest แยกไว้** ตามข้อความ UI ปัจจุบัน
4. รอเข้า User A dataset
5. รอ auto-sync จบโดยไม่กด `ซิงก์ตอนนี้`
6. ตรวจ Project list
7. logout กลับ Guest แล้วตรวจ Guest list

### Expected

- ก่อนตัดสิน claim flow ไม่ควรย้าย Guest data หรือทำให้ Guest row กลายเป็น User row
- หลัง decline และ User A active แล้ว auto-sync เกิดได้
- User A เห็น `T05-S2-CLOUD`
- User A **ไม่เห็น** `T05-S2-GUEST`
- logout กลับ Guest แล้วยังเห็น `T05-S2-GUEST`

**PASS:** auto-sync เริ่มใน User dataset หลัง decision และ Guest data ไม่ถูก upload/reassign  
**FAIL:** Guest row หาย/กลายเป็น User, cloud rowถูกดึงก่อน flow ตัดสิน ownership จนเกิด state ผิด, ต้อง manual sync หลัง sign-in, หรือ identity ผิด

- [x] Scenario 2 PASS

### Claim path

ถ้าต้องการตรวจ claim path เพิ่ม ให้สร้าง Guest data ชุดใหม่และ sign in User A แล้วเลือก claim; หลัง claim สำเร็จให้รอ auto-syncโดยไม่กด manual sync จากนั้นใช้ B pull เพื่อตรวจว่า claimed rows ขึ้น cloud แต่ **ห้ามใช้ข้อมูลชุดเดียวกับ Decline path**.

- [x] Optional claim-path smoke PASS / N/A

## 5. Scenario 3 — Resume จาก background ต้อง auto-sync

**Requirement:** app resume trigger ต้อง request sync สำหรับ authenticated User

### เตรียม

1. A/B sign in User A และ online
2. เปิด A ให้อยู่ foreground แล้วกด Home เพื่อส่ง A ไป background
3. ระหว่าง A อยู่ background บน B สร้าง Project `T05-S3-RESUME` และ manual sync รอสำเร็จ
4. อย่าเปิด A ผ่าน launcher ใหม่; ให้กลับจาก recent apps เพื่อทดสอบ lifecycle resume

### ขั้นตอน Android A

1. เปิด recent apps
2. แตะ ChronoShift เพื่อกลับ foreground
3. **อย่ากด `ซิงก์ตอนนี้`**
4. รอ auto-sync
5. เปิด Project list

### Expected

- A ยังเป็น User A
- `T05-S3-RESUME` ปรากฏหลัง resume
- UI ไม่ crash/ค้าง และไม่ต้องเปิด Account เพื่อเริ่ม sync
- ไม่มี duplicate

**PASS:** cloud change มาถึง A จาก resume trigger โดยไม่ manual sync  
**FAIL:** ต้อง manual sync, ไม่มีข้อมูลใหม่, logout/owner เปลี่ยน, crash หรือ resume ทำให้ UI เสีย state

- [x] Scenario 3 PASS

## 6. Scenario 4 — Local write debounce: sync หลัง write ล่าสุด

**Requirement:** local writes auto-sync หลัง write ล่าสุดประมาณ 3 วินาที ไม่ sync ทันทีทุก keystroke/write

### เตรียม

1. A/B sign in User A, online และ baseline sync สำเร็จ
2. ใช้ Project ใหม่ `T05-S4-WRITE-1`
3. B ไม่ต้องเปิด Account ค้างไว้

### ขั้นตอน Android A

1. สร้าง Project `T05-S4-WRITE-1` และบันทึก
2. ภายในประมาณ 1–2 วินาที แก้ชื่อเป็น `T05-S4-WRITE-2` แล้วบันทึก
3. ภายในอีกประมาณ 1–2 วินาที แก้ชื่อเป็น `T05-S4-WRITE-FINAL` แล้วบันทึก
4. หลังบันทึกครั้งสุดท้าย **อย่ากด manual sync**
5. รอ 4–5 วินาที
6. บน B กด `ซิงก์ตอนนี้` หนึ่งครั้งเพื่อ pull
7. ตรวจ Project บน B

### Expected

- B ได้ state ล่าสุด `T05-S4-WRITE-FINAL`
- ไม่มี Project ซ้ำจากแต่ละ write
- A ไม่ค้าง/กระตุกผิดปกติจากการยิง sync ซ้อน
- ไม่จำเป็นต้องพิสูจน์จำนวน HTTP request ด้วยตา; exact debounce/coalescing count เป็น automated assertion

**PASS:** state หลัง write ล่าสุดขึ้น cloud อัตโนมัติและ B ได้ final state  
**FAIL:** final stateไม่ขึ้นหลังรอ, ต้อง manual sync ที่ A, ได้ stale intermediate stateหลัง successful pull, duplicate หรือ UI มีอาการ sync ซ้อนผิดปกติ

- [x] Scenario 4 PASS

## 7. Scenario 5 — Auto-sync ครบ Project / Task / Event / Subscription

**Requirement ที่เกี่ยวข้อง:** local-write trigger ถูกต่อกับ repository write ของ application tables ทั้งหมด ไม่ใช่เฉพาะ Project

### เตรียม

A/B sign in User A, online และ baseline sync สำเร็จ ใช้ข้อมูลชื่อเฉพาะ scenario:
- Project `T05-S5-PROJECT`
- Task `T05-S5-TASK`
- Event `T05-S5-EVENT`
- Subscription `T05-S5-SUB`

### ขั้นตอน Android A

1. สร้าง Project แล้วบันทึก
2. สร้าง Task ที่ผูก Project นั้นแล้วบันทึก
3. สร้าง Event ที่ผูก Project นั้นแล้วบันทึก
4. สร้าง Subscription แล้วบันทึก
5. หลัง write สุดท้ายรอ 4–5 วินาทีโดยไม่กด manual sync
6. บน B กด `ซิงก์ตอนนี้` หนึ่งครั้งและรอสำเร็จ
7. ตรวจ Space / Time / Sub บน B

### Expected

- B เห็นข้อมูลทั้งสี่ชนิด
- Task/Event relation กับ Project ถูกต้อง
- ไม่มีรายการซ้ำหรือ owner ผิด

**PASS:** local-write auto-trigger ทำให้ทั้งสี่ table เดินทาง A → cloud → B  
**FAIL:** มี table ใดไม่ขึ้นทั้งที่ B pull สำเร็จ, relation ผิด, duplicate หรือข้อมูลข้าม owner

- [x] Scenario 5 PASS

## 8. Scenario 6 — Cached User + เปิดแอปตอน offline ต้องรอเงียบ ๆ

**Regression จาก code review:** startup เดิมมีโอกาสเริ่ม sync จาก cached authenticated session ก่อน refresh ยืนยัน network state ทำให้ offline startup กลายเป็น sync failure ทั้งที่ spec กำหนดให้ cached offline User ใช้ local dataset ต่อและรอเงียบ ๆ

### เตรียม

1. ขณะ online A sign in User A และ manual sync ให้สำเร็จอย่างน้อยหนึ่งครั้ง
2. สร้าง local Project `T05-S6-OFFLINE` และปล่อยให้มี local data ที่มองเห็นได้
3. ปิดแอปจาก recent apps โดยไม่ logout/clear data
4. เปิด Airplane mode หรือปิด Wi-Fi + mobile data **ก่อนเปิดแอปใหม่**

### ขั้นตอน Android A

1. เปิด ChronoShift จาก launcher ขณะ offline
2. รอผ่าน Splash เข้า Space
3. ตรวจว่า User A local dataset ยัง active และ `T05-S6-OFFLINE` ยังอยู่
4. เข้า Settings → Account
5. สังเกต sync status โดย **อย่ากด `ซิงก์ตอนนี้`**
6. กลับหน้า Space และใช้งาน local UI เล็กน้อย เช่นเปิด/ปิด Project
7. เปิด network กลับ
8. ส่งแอป background แล้ว resume เพื่อให้เกิด safe retry trigger
9. รอ auto-sync แล้วตรวจ Account/ข้อมูลตามปกติ

### Expected

- offline startup ไม่ demote User A เป็น Guest
- local data เปิดใช้ได้ตาม offline-first
- **ไม่มี auto-sync failure/error spam ที่เกิดเพียงเพราะ cached session refresh offline**
- Splash ไม่รอ network จนค้าง
- เมื่อ network กลับและ resume ระบบ sync ได้ตามปกติ

**PASS:** cached User เปิด offline ได้เงียบ ๆ, owner/data ไม่เปลี่ยน และ recover เมื่อ online  
**FAIL:** ขึ้น sync failure spam ตั้งแต่ startup โดยผู้ใช้ไม่ได้ manual sync, logout/Guest, local dataหาย, Splash ค้าง หรือ online แล้ว resume ไม่ recover

- [x] Scenario 6 PASS

**2026-12-04:** Scenario 6 กลับมาล้มบน Pixel AVD กับ Supabase จริง เพราะ `initialSession` ที่ Supabase ส่งซ้ำทำให้ auto-sync เริ่มก่อน refresh แก้แล้วใน `92089c2` และตรวจซ้ำผ่านบนอุปกรณ์เดิม ดู [เปิดแอปออฟไลน์แล้วซิงก์ล้มและหยุดฟัง auth](../../troubleshooting/offline-startup-sync-failure.md) automated regression ที่ระบุด้านล่างจับไม่ได้ เพราะ fake repository ไม่ส่ง event ที่ replay ตัวที่จับได้คือเทสต์ของ `SupabaseAuthRepository.watchSession()`

## 9. Scenario 7 — Guest ต้องไม่มี automatic sync

### เตรียม

1. A logout เป็น Guest
2. B/User A cloud ต้องไม่มีรายการชื่อ `T05-S7-GUEST`
3. A online เพื่อให้ถ้ามี bug auto-sync จะมีโอกาสส่งจริง

### ขั้นตอน Android A

1. ใน Guest สร้าง Project `T05-S7-GUEST`
2. รออย่างน้อย 5 วินาที
3. กด Home แล้ว resume ChronoShift
4. รออีก 5 วินาที
5. เข้า Settings → Account ตรวจว่า Guest ไม่มี Sync controls
6. sign in User A แล้ว **decline claim**
7. รอ auto-sync ของ User A
8. ตรวจว่า User A ไม่เห็น `T05-S7-GUEST`
9. logout กลับ Guest

### Expected

- Guest ไม่มี `ซิงก์ตอนนี้`/sync status
- write/resume ตอน Guest ไม่ upload Guest data
- หลัง decline claim User A ไม่เห็น Guest row
- logout กลับ Guest แล้วยังเห็น `T05-S7-GUEST`

**PASS:** Guest data อยู่ local/Guest เท่านั้นตลอด flow  
**FAIL:** Guest มี sync UI, Guest row โผล่ใน User dataset/cloud หรือ Guest rowถูก reassign โดยไม่มี claim

- [x] Scenario 7 PASS

## 10. Scenario 8 — Sign-out / owner switch ต้องหยุด future auto-sync

ส่วนที่ตรวจด้วยมืออย่างปลอดภัยคือ **หลัง identity เปลี่ยนแล้ว** trigger ใหม่ต้องไม่ทำงานใต้ owner เก่า; การบังคับเปลี่ยน owner “กลาง network push พอดี” เป็น race injection และอยู่ใน automated-only ด้านล่าง

### เตรียม

1. A sign in User A และ sync baseline
2. ถ้ามี User B ให้เตรียม account B; ถ้าไม่มี ให้ทำเฉพาะ sign-out → Guest
3. ใช้ชื่อ `T05-S8-A` และ `T05-S8-GUEST`

### ขั้นตอน Android A

1. ขณะ User A สร้าง `T05-S8-A` แล้วรอ auto-sync ให้จบ
2. sign out และยืนยัน
3. ตรวจว่า active dataset เป็น Guest
4. สร้าง Guest Project `T05-S8-GUEST`
5. รอ 5 วินาที แล้ว background/resume
6. sign in User A อีกครั้งและ decline claim
7. ตรวจว่า User A ไม่เห็น Guest row
8. ถ้ามี User B: sign out → sign in B, สร้างข้อมูล B, รอ auto-sync แล้วตรวจด้วย installation อื่นของ B หรือ manual sync

### Expected

- หลัง sign-out auto-trigger ของ User A ไม่ทำงานต่อใน Guest
- Guest write/resume ไม่ถูกส่งในนาม User A
- กลับ User A แล้วเห็นเฉพาะ A dataset
- ถ้าทำ User B path, B trigger sync เฉพาะ B

**PASS:** ไม่มี wrong-owner data หลัง identity transitions  
**FAIL:** Guest/B row ไปโผล่ใน User A, A rowถูกเปลี่ยน owner หรือ trigger หลัง sign-out ยังทำงานใน identity เก่า

- [x] Scenario 8 PASS

## 11. Regression / fault scenarios — automated-only / Manual N/A

**Manual result: N/A — ไม่บังคับทำบน production Android; ใช้ automated verification ที่ผ่านแล้วเป็นหลักฐาน**

รายการต่อไปนี้ **ไม่ควรบังคับบน production Android** เพราะต้องควบคุม timing ภายใน, fake auth state, network completion หรือสร้าง race ที่กดด้วยมือพิสูจน์จำนวนรอบไม่ได้แน่นอน:

1. **Exact 3-second debounce from latest write** — manual Scenario 4 พิสูจน์ end-to-end behavior แต่ boundary/count พิสูจน์โดย `test/features/sync/auto_sync_coordinator_test.dart`: `local writes debounce from the latest write using fake time`.
2. **หลาย trigger ระหว่าง sync ต้องรวมเป็น follow-up รอบเดียว** — พิสูจน์โดย `triggers during a sync coalesce into exactly one following round`; manual ห้ามพยายามตัด network/กด lifecycle แข่งเพื่อเดาจำนวน request.
3. **owner เปลี่ยนขณะรอบ sync กำลังค้าง** — พิสูจน์โดย `owner change cancels queued and debounced work immediately` ร่วมกับ sync-service owner-change regressions; manual Scenario 8 ตรวจเฉพาะ externally observable identity isolation.
4. **confirmed revoke event** — production device ไม่ควรถูกบังคับ revoke token/server session เพื่อ smoke; พิสูจน์โดย `confirmed revoke and sign-out stop future automatic sync`.
5. **cached authenticated state → refresh resolves offline ก่อน startup sync** — manual Scenario 6 ตรวจ Android behavior จริง แต่ deterministic ordering พิสูจน์โดย regression `cached session waits for refresh before startup auto-sync` และ `Guest and cached offline User do not auto-sync or report failure`.
6. **startup trigger ลงถึง transport seam จริง** — พิสูจน์โดย `startup trigger reaches a fake SyncRemote through the sync service`; manual Scenario 1 เสริมด้วย real Supabase end-to-end.
7. **later authenticated owner starts exactly one fresh sync** — พิสูจน์ count โดย `a later authenticated owner starts one fresh sync`.
8. **edit ระหว่าง push / server cursor / rejected row / LWW race** — เป็น sync-engine invariants ของ Ticket 03/04 ไม่ควร fault-inject ซ้ำบน production device; ใช้ `project_sync_service_test.dart`, `all_tables_sync_test.dart` และ Supabase contract tests ที่ผ่านแล้ว

## 12. Final PASS / FAIL gate

Ticket 05 manual smoke ถือว่า **PASS** เมื่อ:

- [x] Scenario 1 startup auto-sync ผ่าน และ Splash ไม่ถูก network sync block
- [x] Scenario 2 sign-in trigger หลัง claim decision ผ่าน
- [x] Scenario 3 resume auto-sync ผ่าน
- [x] Scenario 4 latest-write debounce end-to-end ผ่าน
- [x] Scenario 5 Project/Task/Event/Subscription local-write auto-sync ผ่าน
- [x] Scenario 6 cached offline startup เงียบและ recover ได้
- [x] Scenario 7 Guest ไม่ auto-sync
- [x] Scenario 8 sign-out/identity transition ไม่ทำให้ wrong-owner data
- [x] ไม่พบ crash, unexpected logout, duplicate จาก trigger หรือ data loss
- [x] automated-only cases ในข้อ 11 มีผล automated verification ผ่านแล้ว

ถ้า scenario mandatory ข้อใด FAIL ให้ Ticket คงสถานะ `verification-needed`, จด device/Android version, scenario, ขั้นตอนล่าสุด, สิ่งที่เห็นจริง และ log ที่ปลอดภัยก่อนแก้ ห้ามบันทึก token/client secret/auth payload

## 13. บันทึกผล manual

วันที่ทดสอบ: **2026-09-30**  
Device A / Android: __________  
Device B / Android: __________  
Build/commit หรือ working-tree identifier: __________

| Scenario | ผล | หมายเหตุ |
| --- | --- | --- |
| 1 — startup after identity resolve | [x] PASS | |
| 2 — sign-in after claim decision | [x] PASS | |
| 3 — resume trigger | [x] PASS | |
| 4 — latest-write debounce | [x] PASS | |
| 5 — all four local-write sources | [x] PASS | |
| 6 — cached offline regression | [x] PASS | |
| 7 — Guest no auto-sync | [x] PASS | |
| 8 — identity transition isolation | [x] PASS | |

**Manual Android smoke:** [x] PASS
