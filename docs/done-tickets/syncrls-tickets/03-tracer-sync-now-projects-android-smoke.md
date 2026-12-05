# Ticket 03 — Android manual smoke: Tracer “ซิงก์ตอนนี้” Project

เอกสารนี้ใช้ตรวจ Ticket 03 บน Android จริงหลัง automated verification ผ่านแล้ว ขอบเขตของ Ticket นี้คือ **Project เท่านั้น** และ sync แบบ manual จาก Account; auto-sync ตอนเปิดแอป/resume/หลัง local write เป็น Ticket 05 จึงไม่ใช้เป็นเงื่อนไขผ่านของ checklist นี้

## 1. Prerequisites / configuration

ใช้ Android จริง 2 เครื่องเป็นหลัก (A และ B) เพื่อพิสูจน์ end-to-end ผ่าน Supabase จริง ถ้ามีเครื่องเดียว สามารถใช้เครื่องจริง + Android tester เครื่องที่สองได้ แต่ต้องเป็น installation/storage แยกกัน

ต้องมี:
- Supabase project ที่ deploy migration ของ Ticket 02 แล้ว และใช้ schema/RLS/LWW trigger ปัจจุบัน
- Google provider ใน Supabase เปิดใช้งาน และ Android OAuth config ของ build นี้ใช้งานได้
- Google account **เดียวกัน** ที่ sign in ได้ทั้ง Device A และ Device B
- ถ้าจะตรวจ isolation แบบ User B เพิ่ม ให้มี Google account คนละบัญชีกับ User A
- network ที่เปิด/ปิดได้บน Android ทั้งสองเครื่อง
- build ที่มี config จริง: `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` (หรือ legacy `SUPABASE_ANON_KEY`) และ `GOOGLE_WEB_CLIENT_ID`
- ห้ามใส่ Web OAuth Client Secret ลง APK / dart-define; secret อยู่ฝั่ง Supabase provider เท่านั้น

ตัวอย่าง local tester build:

```text
fvm flutter run --dart-define=SUPABASE_URL=<url> --dart-define=SUPABASE_PUBLISHABLE_KEY=<key> --dart-define=GOOGLE_WEB_CLIENT_ID=<web-client-id>
```

ก่อนเริ่ม ให้แน่ใจว่า automated verification ของ working tree นี้ผ่านแล้ว โดยเฉพาะ `project_sync_service_test.dart`, `auth_widgets_test.dart` และ real-remote contract test ใน CI/local Supabase

> **แก้ไขข้อเท็จจริง (2026-12-05):** real-remote contract test (`supabase_sync_remote_contract_test.dart`) ไม่เคยรันผ่านใน CI ตั้งแต่ ticket นี้จนถึง 2026-12-05 เพราะล้มที่ `signUp` ด้วย assert ของ PKCE ก่อนถึงโค้ด sync ส่วนที่อ้างว่าเทสต์นี้พิสูจน์แล้วจึงเพิ่งเป็นจริงหลังแก้ใน `ca9210d` (CI run `47494344040`) ดู `docs/troubleshooting/contract-test-pkce-async-storage.md`

## 2. กติกาการเตรียมข้อมูล

เพื่อไม่ให้ข้อมูลจากรอบก่อนทำให้ผลกำกวม ให้ใช้ชื่อ Project ที่ไม่ซ้ำกันในแต่ละ scenario เช่น `T03-S1-A`, `T03-S2-CLOUD` และจดชื่อที่ใช้จริงไว้

สำหรับ scenario ที่ต้องการ “เครื่องใหม่/ไม่มี local row” ให้ clear app data หรือ uninstall/reinstall **เฉพาะ Device B** แล้ว sign in User A ใหม่ ห้ามล้าง Device A ที่เป็นต้นทางโดยไม่ตั้งใจ

การลบ Project ใน checklist หมายถึงลบผ่าน UI ปกติของแอป ไม่แก้ Drift/Supabase ด้วยมือ เว้นแต่หัวข้อระบุว่าเป็น automated-only

## 3. Scenario 1 — Signed-in Account แสดง manual sync ครบ

เตรียม: Device A sign in เป็น User A และมี network

ขั้นตอน:
1. เปิด ChronoShift บน Device A
2. เข้า Settings → Account
3. ตรวจว่ามีข้อความ `ซิงก์ล่าสุด …` และปุ่ม `ซิงก์ตอนนี้`
4. กด `ซิงก์ตอนนี้`
5. สังเกตสถานะระหว่างรอจนจบ

Expected:
- ระหว่างทำงานเห็น `กำลังซิงก์…`
- UI ไม่ค้าง/ไม่ crash และไม่เด้งออกจากบัญชี
- เมื่อสำเร็จ `ซิงก์ล่าสุด …` เปลี่ยนเป็นเวลาสำเร็จล่าสุด
- ปุ่มกลับมากดได้หลังรอบจบ
- สถานะ sync อยู่ใน Account ไม่ไปเพิ่ม UI ใน Lenses

PASS เมื่อเห็น flow idle → syncing → success และยังเป็น User A; FAIL ถ้าปุ่มไม่มี, ไม่มี running feedback, crash, logout หรือ success timestamp ไม่อัปเดต

## 4. Scenario 2 — Project จาก A ขึ้น cloud และลง B

เตรียม: A และ B sign in User A เดียวกัน มี network ทั้งคู่ และไม่มี Project ชื่อ `T03-S2-A`

ขั้นตอน:
1. Device A สร้าง Project `T03-S2-A`
2. เข้า Account บน A แล้วกด `ซิงก์ตอนนี้` รอสำเร็จ
3. บน B เข้า Account กด `ซิงก์ตอนนี้`
4. กลับไปหน้า Project/Space บน B

Expected: B เห็น `T03-S2-A` โดยไม่ต้องสร้างซ้ำ และข้อมูล Project ที่แสดงตรงกับ A

PASS เมื่อ Project เดียวกันเดินทาง A → cloud → B ได้; FAIL ถ้าไม่มา, ซ้ำเอง หรือข้อมูลผิด

## 5. Scenario 3 — แก้ไขข้ามสองเครื่อง

เตรียม: ใช้ Project จาก Scenario 2 และ sync ให้ A/B เห็น baseline เดียวกันก่อน

ขั้นตอน:
1. B แก้ชื่อเป็น `T03-S3-B-EDIT`
2. B กด `ซิงก์ตอนนี้` รอสำเร็จ
3. A กด `ซิงก์ตอนนี้`
4. เปิด Project บน A

Expected: A เห็นชื่อ `T03-S3-B-EDIT`; ไม่มี duplicate Project

PASS เมื่อ edit เดินทาง B → A; FAIL ถ้ายังเห็นค่าเก่า, เกิด duplicate หรือ sync ล้มโดยไม่มีเหตุภายนอก

## 6. Scenario 4 — Tombstone/delete ข้ามเครื่อง

เตรียม: A/B มี Project `T03-S4-DELETE` เหมือนกันจากการ sync

ขั้นตอน:
1. A ลบ `T03-S4-DELETE` ผ่าน UI
2. A กด `ซิงก์ตอนนี้` รอสำเร็จ
3. B ตรวจว่า Project ยังอยู่ก่อน pull ได้ถ้ายังไม่ได้ sync
4. B กด `ซิงก์ตอนนี้`
5. กลับหน้า Project/Space

Expected: Project หายจาก UI ของ B หลัง sync และไม่ฟื้นกลับมาเมื่อกด sync ซ้ำ

PASS เมื่อ delete เดินทางเป็น tombstone และไม่ resurrect; FAIL ถ้ายังแสดงหลัง successful sync หรือกลับมาเอง

## 7. Scenario 5 — First-sync merge และห้าม dedupe ตามชื่อ

เตรียม:
- A มี cloud-backed Project ชื่อ `T03-S5-SAME` โดยสร้างบน A แล้ว sync สำเร็จ
- B ต้องเป็น installation/local dataset ที่ยังไม่มี cursor ของ User A
- ก่อน sign in User A บน B ให้มี local row ของ User A ที่เกิดจาก flow ที่รองรับอยู่จริงเท่านั้น หากสร้าง state นี้ผ่าน UI ปกติไม่ได้ ให้ใช้ automated test เป็นหลักสำหรับส่วน local-existing-row
- เป้าหมายคือมี Project คนละ id แต่ชื่อเหมือนกัน

ขั้นตอนเมื่อ state สร้างได้ตามธรรมชาติ:
1. เปิด B ที่มี local Project ชื่อเดียวกันแต่คนละรายการ
2. sign in User A
3. กด `ซิงก์ตอนนี้`
4. เปิดรายการ Projects

Expected: ทั้งสอง Project ยังอยู่ ไม่ถูกเดาว่าเป็นรายการเดียวเพราะชื่อเหมือนกัน

PASS เมื่อสอง id อยู่ครบ; FAIL ถ้ารายการหนึ่งถูกลบทิ้ง/รวมเพราะชื่อ

ถ้าสร้าง precondition นี้ผ่าน production UI อย่างปลอดภัยไม่ได้ ให้ถือ manual = N/A และใช้ automated `first sync merges local and cloud Projects without name dedupe` เป็นหลักฐาน deterministic

## 8. Scenario 6 — Guest privacy / Guest ไม่มี Sync UI

เตรียม: logout เป็น Guest บน A และสร้าง Guest Project `T03-S6-GUEST`

ขั้นตอน:
1. ใช้แอปเป็น Guest และยืนยันว่า Project ใช้งานได้ตามปกติ
2. เข้า Settings → Account
3. ตรวจหน้าจอ Account
4. sign in User A โดย **อย่า claim Guest data** ถ้ามี prompt ให้เลือกทางที่คง Guest data แยกไว้
5. เข้า Account ของ User A และกด `ซิงก์ตอนนี้`
6. logout กลับ Guest

Expected:
- ตอนเป็น Guest ไม่มี `ซิงก์ตอนนี้` และไม่มี sync-status section
- Guest Project ไม่ปรากฏใน User A dataset หลัง sync
- กลับ Guest แล้วยังเห็น `T03-S6-GUEST`

PASS เมื่อ Guest ไม่ถูก sync/claim/reassign โดย manual sync; FAIL ถ้า Guest เห็น sync control หรือ Guest row โผล่ใน User cloud/dataset

## 9. Scenario 7 — Offline manual sync failure ต้องไม่กลายเป็น logout

เตรียม: ขณะ **ยัง online** ให้ A sign in User A จนสำเร็จและ active dataset เป็น User A จากนั้นสร้าง local Project `T03-S7-OFFLINE` และ **ยังไม่กด sync**. ปิด Account sheet ได้ตามปกติ เพราะ signed-in user ต้องกลับเข้า Account ภายหลังผ่าน Settings ได้

ขั้นตอน:
1. ขณะยัง online เปิด Settings → แตะแถว profile/บัญชี และยืนยันว่าเห็น `ซิงก์ตอนนี้` แล้วปิด Account กลับออกมา
2. ปิด Wi-Fi และ mobile data โดย **ไม่ logout และไม่ปิดแอป**
3. ยืนยันว่าแอปยังเปิด User A dataset และยังเห็น `T03-S7-OFFLINE`
4. เปิด Settings → แตะแถว profile/บัญชี เพื่อเข้า Account
5. กด `ซิงก์ตอนนี้`
6. รอจนรอบ sync จบ และตรวจว่ายังแสดง User A ไม่ใช่ Guest
7. กลับหน้า Project ตรวจว่า `T03-S7-OFFLINE` ยังอยู่
8. เปิด network
9. กลับ Settings → Account แล้วกด retry/`ซิงก์ตอนนี้` อีกครั้ง

Expected:
- offline แล้วเห็น `ซิงก์ไม่สำเร็จ · ลองอีกครั้ง`
- ไม่ logout และไม่สลับไป Guest
- local Project ยังอยู่และใช้งานได้
- หลัง network กลับมา retry สำเร็จและ last-sync timestamp อัปเดต

PASS เมื่อ network failure เป็น sync failure เท่านั้นและ recover ได้; FAIL ถ้า logout, active dataset เปลี่ยน, local data หาย หรือ retry ไม่ได้

## 10. Scenario 8 — User isolation บน shared device

เตรียม: มี User A และ User B คนละ Google account ถ้าการสลับบัญชีผ่าน flow ปัจจุบันทำได้โดยไม่ทำลายข้อมูล

ขั้นตอน:
1. sign in User A สร้าง `T03-S8-A` แล้ว sync
2. logout
3. sign in User B
4. สร้าง `T03-S8-B` แล้ว sync
5. ตรวจว่า User B ไม่เห็น `T03-S8-A`
6. logout แล้วกลับ User A
7. sync อีกครั้ง

Expected: User A เห็นเฉพาะ dataset ของ A และ User B เห็นเฉพาะ B; manual sync ของแต่ละคนไม่ย้าย ownership ของ local rows

PASS เมื่อไม่มีข้อมูลข้ามบัญชี; FAIL ถ้า Project ของอีก User โผล่หรือถูกเปลี่ยนเจ้าของ

## 11. Scenario 9 — Accessibility บน Android จริง

เตรียม: sign in User A; Android Settings ตั้ง Font size/Display size ใหญ่ในระดับที่ยังเป็นค่าที่ผู้ใช้เลือกได้จริง

ขั้นตอน:
1. เปิด Settings → Account
2. ตรวจ `ซิงก์ล่าสุด …`, ปุ่ม `ซิงก์ตอนนี้` และ error/retry state ถ้ามีตามธรรมชาติ
3. เปิด TalkBack แล้วเลื่อน focus มาที่ sync controls
4. กด sync ด้วย TalkBack
5. ถ้าเครื่องมี Remove animations/Reduce motion ให้เปิดแล้วทำซ้ำ

Expected:
- ไม่มี overflow/cut-off ที่ทำให้ข้อความหรือปุ่มใช้ไม่ได้
- ปุ่มมีชื่อที่ TalkBack เข้าใจได้และกดได้
- running/failure status สื่อสารได้ ไม่ต้องอาศัย animation อย่างเดียว
- reduced motion ไม่ทำให้ flow ใช้งานไม่ได้

PASS เมื่อ controls อ่านและใช้งานได้จริง; FAIL ถ้าปุ่มถูกตัด, focus ไม่ถึง, label ไม่มีความหมาย หรือสถานะสำคัญรับรู้ไม่ได้

## 12. Regression/fault scenarios ที่ไม่บังคับบน production device

กรณีต่อไปนี้สำคัญ แต่ไม่ควรบังคับให้แก้ DB, clock หรือแทรก race/fault ใน production build:

- **edit ระหว่าง push** — timing ไม่ deterministic บน UI; พิสูจน์โดย `edit during push stays pending`
- **owner เปลี่ยนระหว่าง push** — regression จาก code review รอบ Ticket 03; ไม่ควรบังคับกด logout แข่งกับ network timing พิสูจน์โดย `owner change during push stops before clearing pending or pulling`
- **remote row id ชนกับ local row ของ owner อื่น** — ต้องสร้าง state ภายในที่ UI ปกติไม่ควรสร้าง พิสูจน์โดย `Guest and other local User rows never upload or get reassigned`
- **device/client clock drift รุนแรง** — ไม่ควรเปลี่ยนนาฬิกาเครื่องเพื่อ QA เพราะกระทบ auth/TLS/ระบบอื่น พิสูจน์โดย `server cursor, not client clock, finds later server changes`
- **older edit/delete มาถึง server ทีหลัง** — race/order injection พิสูจน์โดย `LWW keeps newer edit when older edit or delete arrives later` และ real Supabase contract
- **batch request ล้มแล้วแยก accepted/rejected รายแถว** — ต้องจงใจส่ง row ที่ RLS ปฏิเสธ ไม่ควรสร้างผ่าน production UI; real `supabase_sync_remote_contract_test.dart` พิสูจน์ valid row สำเร็จและ wrong-owner row ถูก reject หลัง batch fallback
- **cursor overlap / pagination boundary** — เป็น transport/order invariant ที่ manual UI ระบุผลเชิงสาเหตุไม่ได้ ให้ contract/engine tests เป็นหลักฐาน
- **forced malformed/rejected Project** — production UI ป้องกัน invalid state อยู่แล้ว ไม่ต้อง bypass validation เพื่อ smoke

Network-offline ใน Scenario 7 **ยังเป็น mandatory manual** เพราะเป็น fault ที่ปลอดภัยและพิสูจน์ Android lifecycle/session + real transport behavior ได้

## 13. เกณฑ์ PASS / FAIL รวม

ผลทดสอบวันที่ **2026-09-29: PASS**

- [x] Scenario 1, 2, 3, 4, 6, 7 และ 9 ผ่าน manual Android smoke ครบ
- [x] Scenario 8 — User A/B isolation ผ่าน manual Android smoke
- [x] Scenario 5 — manual N/A สำหรับ precondition ที่ production UI สร้างอย่างปลอดภัยไม่ได้; automated regression `first sync merges local and cloud Projects without name dedupe` ผ่าน
- [x] Fault-injection-only ในข้อ 12 — manual N/A; ใช้ automated verification ที่ผ่านแล้วเป็นหลักฐาน
- [x] ไม่พบ Guest data ถูก upload/ย้ายเข้า User โดย manual sync
- [x] ไม่พบ User A เห็นหรือ upload Project ของ User B
- [x] network failure ไม่ทำให้ logout/สลับ owner
- [x] successful sync ไม่ทำ Project สูญหายหรือ duplicate จากการ dedupe ตามชื่อ
- [x] delete ที่ sync สำเร็จไม่ resurrect บนอีกเครื่อง
- [x] Account sync controls ใช้งานได้บน Android จริง

## 14. บันทึกผล

วันที่ทดสอบ: **2026-09-29**

| รายการ | วิธีตรวจ | ผล |
| --- | --- | --- |
| Scenario 1 — Account manual sync states | Manual Android | [x] PASS |
| Scenario 2 — A → cloud → B create | Manual Android | [x] PASS |
| Scenario 3 — cross-device edit | Manual Android | [x] PASS |
| Scenario 4 — cross-device tombstone/delete | Manual Android | [x] PASS |
| Scenario 5 — first-sync merge / no name dedupe | Manual N/A สำหรับ precondition ที่ production UI สร้างอย่างปลอดภัยไม่ได้; automated regression เป็นหลักฐาน | [x] PASS (automated-only / manual N/A) |
| Scenario 6 — Guest privacy | Manual Android | [x] PASS |
| Scenario 7 — offline failure + retry ไม่ logout | Manual Android | [x] PASS |
| Scenario 8 — User A/B isolation | Manual Android | [x] PASS |
| Scenario 9 — Android accessibility | Manual Android | [x] PASS |
| Regression/fault scenarios ในข้อ 12 | Automated-only; manual N/A | [x] PASS |

**ผลรวม:** [x] PASS  [ ] FAIL

หมายเหตุ: ผู้ทดสอบยืนยันว่า manual Android smoke ที่บังคับผ่านทั้งหมดเมื่อ 2026-09-29; Scenario 5 ส่วน precondition เฉพาะและ fault-injection ในข้อ 12 เป็น manual N/A ตามเอกสารและอ้างอิง automated verification ที่ผ่านแล้ว.
