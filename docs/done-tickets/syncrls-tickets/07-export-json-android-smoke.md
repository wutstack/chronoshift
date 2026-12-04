# Ticket 07 — Manual Android Smoke: Export JSON

เอกสารนี้ใช้ตรวจ Ticket 07 บน Android เครื่องจริง หลัง code review และ automated verification ผ่านแล้ว โดยเน้นสิ่งที่ CI/widget test พิสูจน์แทน Android platform จริงไม่ได้: การเปิด system save picker, เลือกตำแหน่งบันทึก, ได้ไฟล์จริง, เปิดไฟล์จาก Android ได้, JSON ที่ออกมาถูก scope ตาม active identity และยังใช้งานได้เมื่อสลับ Guest/User

> Source of truth: [07-export-json.md](07-export-json.md), ส่วน Export / Import ใน [spec.md](spec.md), และ ownership boundary ใน [../spec-auth.md](../../spec-auth.md)

## สถานะ

- Automated verification: ผ่านแล้ว
- Standalone Manual Android smoke ของ Ticket 07: **ปิดโดยไม่รันแยก**
- Manual verification ของ Export จะไปรัน **พร้อม Ticket 08 — Import JSON** เป็น combined Export → Import round-trip smoke บน Android จริง
- Checklist ด้านล่างคงไว้เป็น requirement/reference ของฝั่ง Export เพื่อให้ Ticket 08 combined smoke ต้องครอบสิ่งเหล่านี้ครบ
- Combined Ticket 07 + Ticket 08 Android smoke: **PASS — 2026-10-06** ผลอยู่ใน [08-import-json-android-smoke.md](08-import-json-android-smoke.md) Ticket 07 จึงปิดเป็น `done`

---

# 1. Prerequisites / config

## 1.1 Build ที่ใช้

ใช้ working tree ของ Ticket 07 และ Flutter ผ่าน FVM ของ workspace นี้

ถ้าจะทดสอบเฉพาะ Guest export ไม่จำเป็นต้อง sign in แต่ checklist ฉบับเต็มต้องทดสอบทั้ง Guest และ User ดังนั้น build ที่ใช้ควรมี Auth config จริงเหมือน auth smoke เดิม:

- `SUPABASE_URL`
- `SUPABASE_PUBLISHABLE_KEY` หรือ key ที่ project ปัจจุบันรองรับ
- `GOOGLE_WEB_CLIENT_ID` ซึ่งเป็น Google OAuth **Web client ID** ที่ใช้คู่กับ Supabase Google provider
- Google Android OAuth client ต้องตรง package `com.chronoshift.chronoshifts` และ SHA ของ signing key ที่ใช้ทดสอบ

ห้ามใส่ Google Web Client Secret ลง Flutter, source code, screenshot, log หรือเอกสารผล smoke

ตัวอย่าง PowerShell จาก root ของ repo:

```powershell
fvm flutter run -d <DEVICE_ID> `
  --dart-define=SUPABASE_URL=<YOUR_SUPABASE_URL> `
  --dart-define=SUPABASE_PUBLISHABLE_KEY=<YOUR_PUBLISHABLE_KEY> `
  --dart-define=GOOGLE_WEB_CLIENT_ID=<YOUR_WEB_CLIENT_ID>
```

ถ้าใช้ Firebase App Distribution/tester APK ที่ embed config เหล่านี้ไว้แล้ว ไม่ต้องส่ง dart-define ซ้ำ

## 1.2 อุปกรณ์และแอปช่วยตรวจไฟล์

ต้องมี:

- Android จริง 1 เครื่อง
- Google test account A ที่ sign in ChronoShift ผ่าน Google/Supabase ได้จริง
- Android Files / Files by Google หรือ file manager ที่เปิดตำแหน่งที่บันทึกได้
- แอปที่เปิดไฟล์ JSON เป็นข้อความได้ เช่น text editor/file viewer ที่มีอยู่บนเครื่อง
- พื้นที่ว่างพอสำหรับไฟล์เล็ก ๆ หลายไฟล์

ถ้า Google OAuth app ยังอยู่สถานะ Testing ให้ account A อยู่ใน Test users

## 1.3 บันทึกข้อมูลรอบทดสอบ

จดก่อนเริ่ม:

- Device model:
- Android version:
- Build/source HEAD:
- วันที่/เวลา:
- Account A:
- Folder ที่ใช้เก็บไฟล์ smoke:

ห้ามจด access token, refresh token, client secret หรือ auth payload

---

# 2. เตรียม app state ก่อนเริ่ม

แนะนำให้เริ่มจาก app data ใหม่เพื่อให้ marker อ่านง่ายและรู้แน่ชัดว่าไฟล์ไหนมาจาก owner ไหน

ผ่าน Android UI:

`Settings → Apps → ChronoShifts → Storage → Clear data / Clear storage`

หรือ ADB:

```powershell
adb shell pm clear com.chronoshift.chronoshifts
```

หลัง clear data:

- [ ] เปิด ChronoShift แล้ว Splash เข้า Space ได้โดยไม่บังคับ Login
- [ ] Settings แสดงสถานะ Guest / ทางเข้าสู่ Account
- [ ] ไม่มี marker `T7 ...` จากการทดสอบเก่า

> หลังจากเริ่มสร้าง Guest dataset ในข้อ 3 แล้ว **ห้าม Clear data / reinstall** จนจบ owner-isolation scenarios เพราะต้องพิสูจน์ว่า Guest และ User datasets อยู่ร่วมเครื่องเดียวกันและ export ไม่รั่วข้ามกัน

สร้าง folder สำหรับผลทดสอบใน file picker ถ้าสะดวก เช่น `Downloads/ChronoShift-T7-Smoke/` เพื่อแยกไฟล์จากรอบอื่น

---

# 3. Marker และข้อมูลที่ใช้

ใช้ชื่อเหล่านี้ตรง ๆ เพื่อค้นใน JSON ได้ง่าย

## Guest

- Project: `T7 GUEST PROJECT`
- Task: `T7 GUEST TASK`
- Task ที่จะลบ: `T7 GUEST DELETED TASK`
- Event: `T7 GUEST EVENT`
- Subscription: `T7 GUEST SUB`

## User A

- Project: `T7 USER A PROJECT`
- Task: `T7 USER A TASK`
- Event: `T7 USER A EVENT`
- Subscription: `T7 USER A SUB`

ตอนกรอกฟอร์ม ให้เติม field ที่ UI เปิดให้กรอกเพื่อช่วยตรวจ domain fields ใน JSON:

- Project: ตั้งสี และ start/end date ถ้ามี
- Task: ตั้ง start/end date, detail, note และ done ตามที่ต้องการ
- Event: เลือกวันที่จำง่าย, start/end time, online/onsite และ field เฉพาะประเภทถ้ามี
- Subscription: ตั้ง category, billing cycle, price, currency, next billing date, payment/account/note/auto renew/status ตามที่ UI เปิดให้ใช้

---

# 4. Scenario 1 — Guest export บันทึกไฟล์จริงและเปิดได้

## เตรียมข้อมูล

ขณะยังเป็น Guest:

1. สร้าง Project `T7 GUEST PROJECT`
2. สร้าง Task `T7 GUEST TASK` และผูกกับ Project Guest
3. สร้าง Task `T7 GUEST DELETED TASK` และผูกกับ Project Guest
4. สร้าง Event `T7 GUEST EVENT` และผูกกับ Project Guest
5. สร้าง Subscription `T7 GUEST SUB`
6. เปิด Task `T7 GUEST DELETED TASK` แล้วลบ
7. ยืนยันใน UI ว่า task ที่ลบหายจากรายการปกติ แต่ Guest marker อื่นยังอยู่

## ขั้นตอนกดบน Android

1. เปิด Settings จากปุ่มตั้งค่ามุมซ้ายบน
2. หาแถว **ส่งออกข้อมูล**
3. กด **ส่งออกข้อมูล**
4. ต้องเปิด Android save/file picker จริง
5. เลือก folder ที่เตรียมไว้ เช่น `Downloads/ChronoShift-T7-Smoke/`
6. ใช้ชื่อ default `chronoshifts-export.json` หรือถ้าระบบอนุญาตให้แก้ชื่อ ให้ตั้งเป็น `t7-guest.json`
7. กด Save/บันทึก
8. กลับเข้า ChronoShift
9. เปิด Files/file manager
10. ไป folder ที่เลือก
11. แตะไฟล์ที่เพิ่งบันทึก และเปิดด้วย text/JSON viewer

## Expected result

ใน ChronoShift:

- [ ] แถว **ส่งออกข้อมูล** กดได้จริง
- [ ] หลัง save สำเร็จเห็นข้อความ **ส่งออกข้อมูลแล้ว**
- [ ] แอปไม่ crash / freeze / ปิด Settings เองผิดปกติ

ใน Files/file manager:

- [ ] มีไฟล์จริงในตำแหน่งที่เลือก
- [ ] ไฟล์เปิดได้และเป็น JSON text ไม่ใช่ไฟล์ว่าง/ไฟล์เสีย

Top-level JSON ต้องมี:

- [ ] `"format": "chronoshifts-export"`
- [ ] `"version": 1`
- [ ] `"exportedAt"` เป็น timestamp ที่ parse ได้และใกล้เวลาที่ export
- [ ] `"projects"` เป็น array
- [ ] `"tasks"` เป็น array
- [ ] `"events"` เป็น array
- [ ] `"subscriptions"` เป็น array

ข้อมูล Guest:

- [ ] พบ `T7 GUEST PROJECT`
- [ ] พบ `T7 GUEST TASK`
- [ ] พบ `T7 GUEST EVENT`
- [ ] พบ `T7 GUEST SUB`
- [ ] พบ `T7 GUEST DELETED TASK` ใน JSON แม้ไม่อยู่ใน UI ปกติแล้ว
- [ ] row ของ `T7 GUEST DELETED TASK` มี `deleted_at` ที่ไม่ใช่ `null`

ทุก row ต้องมี domain fields ของชนิดนั้น รวม `updated_at` และ `deleted_at`:

### Project

คาดว่าเห็น field อย่างน้อย:

`id, name, color, start_date, end_date, created_at, updated_at, deleted_at`

### Task

คาดว่าเห็น:

`id, project_id, title, done, start_date, end_date, detail, note, created_at, updated_at, deleted_at`

### Event

คาดว่าเห็น:

`id, project_id, title, event_date, start_time, end_time, kind, meeting_link, travel_minutes, created_at, updated_at, deleted_at`

### Subscription

คาดว่าเห็น:

`id, name, category, billing_cycle, price, currency, next_billing_date, payment, account, auto_renew, note, status, created_at, updated_at, deleted_at`

field ที่ **ห้ามมี** ใน row ทุกชนิด:

- [ ] ไม่มี `user_id`
- [ ] ไม่มี `sync_pending`
- [ ] ไม่มี `server_updated_at`
- [ ] ไม่มี field ภายในที่เป็น sync metadata อื่นจาก implementation

## PASS / FAIL

**PASS** เมื่อไฟล์ถูกบันทึกในตำแหน่งที่เลือก เปิดได้จริง และ JSON ผ่านทุก assertion ด้านบน

**FAIL** ถ้าอย่างใดอย่างหนึ่งเกิดขึ้น:

- กด export แล้วไม่เปิด picker
- เลือก path แล้วไม่มีไฟล์
- เปิดไฟล์ไม่ได้ / JSON malformed
- top-level key ขาด
- marker Guest ชนิดใดชนิดหนึ่งหาย
- tombstone ที่ลบแล้วหายจาก export
- มี `user_id` หรือ sync field หลุดในไฟล์
- app crash/freeze ระหว่าง save

**ผล Scenario 1:** [ ] PASS / [ ] FAIL

---

# 5. Scenario 2 — Cancel save picker ต้องเป็น no-op และ retry ได้

## เตรียม

ใช้ Guest dataset จาก Scenario 1 ต่อได้ ไม่ต้องสร้างข้อมูลใหม่

ก่อนเริ่มให้ดู folder ที่ใช้ทดสอบและจดจำนวน/ชื่อไฟล์ล่าสุด เพื่อรู้ว่ามีไฟล์ใหม่เกิดหรือไม่

## ขั้นตอน

1. กลับ ChronoShift → Settings
2. กด **ส่งออกข้อมูล**
3. เมื่อ Android save picker เปิด ให้กด Back / Cancel โดย **ไม่กด Save**
4. กลับ Settings
5. ตรวจ folder ใน Files ว่าไม่มีไฟล์ใหม่จากการ cancel
6. กลับ Settings อีกครั้ง
7. กด **ส่งออกข้อมูล** ซ้ำ
8. รอบนี้เลือก path แล้ว Save จริง

## Expected result

หลัง cancel:

- [ ] ไม่มีข้อความ **ส่งออกข้อมูลแล้ว**
- [ ] ไม่มีข้อความ **ส่งออกข้อมูลไม่สำเร็จ กรุณาลองใหม่**
- [ ] ไม่มีไฟล์ใหม่เกิดจากรอบ cancel
- [ ] Settings ยังใช้งานต่อได้
- [ ] ปุ่ม **ส่งออกข้อมูล** ยังกดซ้ำได้

หลัง retry:

- [ ] picker เปิดอีกครั้ง
- [ ] save สำเร็จ
- [ ] เห็น **ส่งออกข้อมูลแล้ว**
- [ ] ไฟล์รอบ retry เปิดได้จริง

## PASS / FAIL

**PASS** เมื่อ cancel ไม่มี side effect และ retry สำเร็จโดยไม่ต้อง restart app

**FAIL** ถ้า cancel สร้างไฟล์, แสดง success/error ผิด, ปุ่มค้าง disabled, หรือ retry ใช้ไม่ได้

**ผล Scenario 2:** [ ] PASS / [ ] FAIL

---

# 6. Scenario 3 — User A export ต้องไม่รั่ว Guest rows

Scenario นี้พิสูจน์ active-identity isolation บนไฟล์จริง ไม่ใช่แค่ UI

## เตรียม User A

1. Guest dataset จาก Scenario 1 ต้องยังอยู่บนเครื่อง
2. เปิด Settings → Account
3. กด **เข้าสู่ระบบด้วย Google**
4. เลือก test account A
5. ถ้ามี prompt เชื่อมข้อมูล Guest ให้เลือก **ใช้บัญชีโดยไม่เชื่อมข้อมูล**
   - จุดประสงค์คือเก็บ Guest dataset ไว้คนละ owner เพื่อใช้ตรวจ leakage
6. หลัง User A active ให้เปิด Space/Time/Sub และยืนยันว่า Guest markers ไม่แสดง
7. สร้าง:
   - `T7 USER A PROJECT`
   - `T7 USER A TASK` ผูก Project A
   - `T7 USER A EVENT` ผูก Project A
   - `T7 USER A SUB`

## ขั้นตอน export User A

1. ขณะ Account A ยัง active เปิด Settings
2. ตรวจว่า profile ใน Settings คือ account A
3. กด **ส่งออกข้อมูล**
4. เลือก folder เดิมแต่ใช้ชื่อแยกจาก Guest เช่น `t7-user-a.json`
5. Save
6. เปิดไฟล์ User A จาก Files/text viewer

## Expected result

ในไฟล์ User A:

- [ ] พบ `T7 USER A PROJECT`
- [ ] พบ `T7 USER A TASK`
- [ ] พบ `T7 USER A EVENT`
- [ ] พบ `T7 USER A SUB`

และ **ต้องไม่พบ**:

- [ ] `T7 GUEST PROJECT`
- [ ] `T7 GUEST TASK`
- [ ] `T7 GUEST DELETED TASK`
- [ ] `T7 GUEST EVENT`
- [ ] `T7 GUEST SUB`

รวมทั้ง:

- [ ] ไม่มี `user_id`
- [ ] ไม่มี `sync_pending`
- [ ] ไม่มี `server_updated_at`

## PASS / FAIL

**PASS** เมื่อไฟล์ User A มีเฉพาะ dataset ของ User A และไม่มี Guest marker แม้ Guest rows ยังอยู่จริงบนเครื่องเดียวกัน

**FAIL** ทันทีถ้า marker Guest ใด ๆ หลุดเข้าไฟล์ User A

**ผล Scenario 3:** [ ] PASS / [ ] FAIL

---

# 7. Scenario 4 — Logout กลับ Guest แล้ว export ต้องกลับไปชุด Guest เดิม

Scenario นี้จับ regression ที่ export อาจเก็บ owner เก่าค้าง หรือ Settings/DI lifecycle ใช้ state ผิดหลัง identity switch

## ขั้นตอน

1. ขณะ User A active เปิด Settings
2. Sign out และยืนยัน
3. กลับ Space/Time/Sub
4. ยืนยันว่า Guest markers กลับมา และ User A markers ไม่แสดง
5. เปิด Settings
6. กด **ส่งออกข้อมูล**
7. Save เป็นไฟล์ใหม่ เช่น `t7-guest-after-user-a.json`
8. เปิดไฟล์

## Expected result

ไฟล์ Guest หลัง logout:

- [ ] พบ Guest markers ทั้ง Project/Task/Event/Subscription
- [ ] พบ `T7 GUEST DELETED TASK` tombstone
- [ ] ไม่พบ `T7 USER A PROJECT`
- [ ] ไม่พบ `T7 USER A TASK`
- [ ] ไม่พบ `T7 USER A EVENT`
- [ ] ไม่พบ `T7 USER A SUB`
- [ ] ไม่มี owner/sync fields

## PASS / FAIL

**PASS** เมื่อ export เปลี่ยนตาม active owner หลัง logout โดยไม่ต้อง restart app

**FAIL** ถ้าไฟล์ยังเป็นชุด User A, มีข้อมูลผสม, หรือ Guest rows หายทั้งที่ยังอยู่บนเครื่อง

**ผล Scenario 4:** [ ] PASS / [ ] FAIL

---

# 8. Scenario 5 — Large text + Android accessibility path

Code review รอบ Ticket 07 เคยพบว่า large-text test เดิมใช้ viewport กว้างเกิน mobile จริง จึงเพิ่ม regression test ที่ 372×900 แล้ว แต่ Android จริงยังต้องเช็ก layout/platform interaction อย่างน้อยหนึ่งรอบ

## 8.1 Large text

1. Android Settings → Display / Accessibility → Font size
2. ปรับ font ใหญ่สุดหรือใกล้เคียง 2× เท่าที่เครื่องรองรับ
3. กลับ ChronoShift
4. เปิด Settings
5. เลื่อนไปแถว **ส่งออกข้อมูล**
6. กด export แล้ว Cancel หนึ่งรอบ เพื่อไม่สร้างไฟล์เพิ่มโดยไม่จำเป็น

Expected:

- [ ] แถวส่งออกข้อมูลไม่ overflow / clip แบบใช้งานไม่ได้
- [ ] ข้อความหลักยังอ่านได้
- [ ] แถวยังกดได้ง่าย ไม่ต้องแตะ pixel เล็ก ๆ
- [ ] save picker ยังเปิดได้
- [ ] กลับจาก picker แล้ว Settings ยังปกติ

## 8.2 TalkBack / screen reader

ถ้าเครื่องทดสอบเปิด TalkBack ได้ ให้ทำรอบนี้ด้วย:

1. เปิด TalkBack
2. เปิด ChronoShift → Settings
3. เลื่อน focus ไปที่ export control

Expected:

- [ ] TalkBack อ่าน label **ส่งออกข้อมูล**
- [ ] control ถูกใช้งานเป็น action/button ได้
- [ ] activate แล้วเปิด save picker
- [ ] ไม่มี control ซ้ำสองครั้งจาก semantics ซ้อนกัน

> ถ้าสภาพแวดล้อมทดสอบไม่อนุญาต TalkBack ให้บันทึกว่าไม่ได้รันส่วน 8.2; semantics ถูกพิสูจน์ด้วย automated widget test ตามข้อ 10 แต่ large-text Android จริงใน 8.1 ยังเป็น mandatory

**ผล Scenario 5:** [ ] PASS / [ ] FAIL

---

# 9. Regression scenarios ที่ automated test อย่างเดียวไม่พอ

รายการต่อไปนี้ต้องใช้ Android จริงเพราะเกี่ยวกับ plugin/platform/file-provider behavior:

1. **system save picker เปิดจริงจาก Settings**
   - widget test ใช้ fake `ExportFileSaver` จึงไม่พิสูจน์ Android plugin registration หรือ picker UI

2. **เลือกตำแหน่งเองแล้วมีไฟล์จริงใน location นั้น**
   - automated test พิสูจน์ว่า JSON string ถูกส่งเข้า saver แต่ไม่พิสูจน์ Android filesystem/document provider

3. **ไฟล์ที่ save แล้วเปิดจาก Files/แอปภายนอกได้จริง**
   - จับ encoding/empty file/platform write issue ที่ fake saver มองไม่เห็น

4. **Cancel Android picker แล้วกลับเข้าแอปได้สะอาด**
   - widget test พิสูจน์ state machine แต่ Android Back/Cancel behavior ของ picker ต้องเช็กจริง

5. **สลับ Guest → User A → Guest โดยไม่ restart แล้ว export ตาม active identity**
   - repository test พิสูจน์ query scope แต่ Android smoke พิสูจน์ wiring จริงระหว่าง Auth/ActiveOwner/Settings/ExportCubit/file picker

6. **large system text บนขนาดจอ Android จริง**
   - regression test ใช้ mobile viewport แล้ว แต่ OEM font scaling / insets / actual device layout ยังควรเช็กหนึ่งรอบ

---

# 10. Scenario ที่ไม่ควร fault-inject บน production/tester device

ไม่ต้องทำสิ่งต่อไปนี้เพื่อให้ Ticket 07 ผ่าน เพราะต้องดัดแปลงเครื่อง/ฐานข้อมูลหรือเสี่ยงทำ QA state เสีย

## 10.1 บังคับ save failure ด้วย disk full / provider crash / permission sabotage

ไม่ต้องทำให้ storage เต็ม, kill system Documents provider, แก้ permission แบบผิดปกติ หรือทำให้ filesystem เสียเพื่อบังคับ error

Automated test ที่พิสูจน์แทน:

`test/features/export/presentation/export_settings_section_test.dart`

test:

- `save failure is clear and export remains retryable`

พิสูจน์ว่าเมื่อ saver throw:

- แสดง `ส่งออกข้อมูลไม่สำเร็จ กรุณาลองใหม่`
- มี live-region semantics
- retry ได้และสำเร็จในครั้งถัดไป

ถ้าระหว่าง manual smoke เกิด save failure **ตามธรรมชาติ** ให้ตรวจว่าข้อความนี้แสดงและลอง retry ได้ แต่ไม่ต้องสร้าง failure ขึ้นเอง

## 10.2 แก้ SQLite ตรง ๆ เพื่อสร้าง foreign-owner rows

ไม่ต้อง root เครื่อง, pull/แก้ database, หรือ forge `user_id` เพื่อทดสอบ leakage

Automated test:

`test/features/export/data/drift_export_repository_test.dart`

พิสูจน์ทั้ง:

- User A export ไม่รวม User B / Guest rows
- Guest export ไม่รวม User rows
- ครบ Project / Task / Event / Subscription
- ไม่มี `user_id`, `sync_pending`, `server_updated_at`

## 10.3 Inject malformed JSON / import cases

Ticket 07 เป็น Export เท่านั้น การ import ไฟล์เสีย, version ไม่รองรับ, LWW merge และ atomic rollback เป็น Ticket 08 ห้ามขยาย smoke นี้ไปทดสอบ Import

---

# 11. Automated evidence ที่รองรับ smoke นี้

ก่อน manual smoke รอบนี้ automated verification ผ่านแล้วด้วย:

`test/features/export/data/drift_export_repository_test.dart`

- export content ครบ
- top-level format/version/exportedAt
- domain fields
- tombstone / `deleted_at`
- active-owner isolation
- Guest isolation ครบ 4 application tables
- ไม่มี owner/sync fields

`test/features/export/presentation/export_settings_section_test.dart`

- successful save
- cancel no-op
- save failure + retry
- live-region semantics
- mobile-width large text / touch target

`test/app_test.dart`

- Settings จริงมี export entry และ semantics label

Project gates ล่าสุดก่อนสร้าง checklist:

- `fvm flutter analyze` — no issues
- `fvm flutter test --coverage` — 587 passed, 2 skipped, 0 failed
- coverage gate — 93.7% ผ่านเกณฑ์ 80%
- `git diff --check` — ผ่าน

---

# 12. Closure / Combined verification

Standalone smoke ของ Ticket 07 **ไม่ต้องรันแยกแล้ว** และเอกสารนี้ปิดในฐานะ checklist อิสระ

ให้ Ticket 08 Android smoke นำ mandatory requirements ด้านล่างไปรวมใน flow เดียว โดยเฉพาะ Export → เก็บไฟล์จริง → clear/reinstall → Import → ตรวจข้อมูลกลับมาครบ

เมื่อ combined Ticket 07 + Ticket 08 smoke รันจริง Ticket 07 ถือว่า manual verification **PASS** เมื่อ mandatory scenarios ต่อไปนี้ผ่าน:

- [ ] Scenario 1 — Guest export บันทึกและเปิด JSON จริงได้
- [ ] Scenario 2 — Cancel เป็น no-op และ retry ได้
- [ ] Scenario 3 — User A export ไม่รั่ว Guest rows
- [ ] Scenario 4 — Logout กลับ Guest แล้ว export ตาม Guest dataset ทันที
- [ ] Scenario 5.1 — Large text บน Android จริงยังใช้งาน export ได้
- [ ] เปิดไฟล์อย่างน้อยหนึ่งไฟล์แล้วตรวจ top-level schema + forbidden fields ด้วยตาจริงครบ
- [ ] ไม่มี crash / hang / corrupted file ตลอด flow

TalkBack 8.2:

- [ ] PASS
- [ ] NOT RUN — environment ไม่สะดวก; automated semantics test ผ่านแล้ว
- [ ] FAIL

**Standalone Ticket 07 smoke:** [x] CLOSED — moved to combined Ticket 07 + Ticket 08 Android smoke

**Combined verification result:** [ ] PASS / [ ] FAIL / [x] NOT RUN YET

ถ้า FAIL ให้จด:

- Scenario:
- ขั้นตอนล่าสุดก่อน fail:
- Expected:
- Actual:
- Device / Android:
- ชื่อไฟล์และ location:
- Screenshot/log ที่ไม่มี secret:
- ทำซ้ำได้หรือไม่:

อย่า Clear data ทันทีหลัง FAIL ถ้ายังต้องเก็บ evidence ของ Guest/User isolation หรือไฟล์ export ที่ผิดไว้ตรวจต่อ
