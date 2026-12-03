# Ticket 09 — Android manual smoke: Delete Account

เอกสารนี้ใช้ตรวจ Ticket 09 บน Android จริงกับ Supabase project จริง หลัง automated verification ผ่านแล้ว สิ่งที่เทสต์อัตโนมัติพิสูจน์แทนไม่ได้คือ RPC `delete_my_account()` บน server จริง, cascade ของแถวบน cloud, Google/Supabase session หลังบัญชีหาย และการเข้าสู่ระบบด้วย Google เดิมอีกครั้ง

> Source of truth: [09-delete-account.md](09-delete-account.md), ส่วน Delete Account ใน [spec.md](spec.md), ownership boundary ใน [../spec-auth.md](../spec-auth.md)

## สถานะ

- Automated verification: ผ่านแล้ว (ดูหัวข้อ 9)
- Manual Android smoke: **ยังไม่ได้รัน**

> **คำเตือน:** การลบบัญชีกู้คืนไม่ได้ ใช้ Google test account ที่ทิ้งได้เท่านั้น ห้ามใช้บัญชีที่มีข้อมูลจริง

---

## 1. Prerequisites / configuration

ต้องมี:

- Android จริง 1 เครื่อง (เครื่อง A) ถ้าจะทำ Scenario 6 ต้องมีเครื่องที่สอง (B) หรือ emulator ที่ storage แยก
- Supabase project ที่ deploy migration ของ Ticket 02 แล้ว ซึ่งมีฟังก์ชัน `public.delete_my_account()`
- Google test account **A** (บัญชีที่จะถูกลบ) และถ้าทำได้ **B** (บัญชีที่ต้องไม่ถูกแตะ)
- สิทธิ์เปิด SQL Editor ของ Supabase project เพื่อตรวจแถวบน cloud
- build ที่มี config จริง: `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` และ `GOOGLE_WEB_CLIENT_ID`

```powershell
fvm flutter run -d <DEVICE_ID> `
  --dart-define=SUPABASE_URL=<YOUR_SUPABASE_URL> `
  --dart-define=SUPABASE_PUBLISHABLE_KEY=<YOUR_PUBLISHABLE_KEY> `
  --dart-define=GOOGLE_WEB_CLIENT_ID=<YOUR_WEB_CLIENT_ID>
```

ห้ามใส่ Google Web Client Secret ลง APK, source, screenshot หรือเอกสารผล smoke

### 1.1 SQL ที่ใช้ตรวจ cloud

หา id ของบัญชี:

```sql
select id, email, created_at from auth.users where email = '<EMAIL>';
```

นับแถวของ User หนึ่งคน รวมแถวที่ลบแบบ soft delete แล้ว:

```sql
select 'projects' as t, count(*) from public.projects where user_id = '<USER_ID>'
union all select 'tasks', count(*) from public.tasks where user_id = '<USER_ID>'
union all select 'events', count(*) from public.events where user_id = '<USER_ID>'
union all select 'subscriptions', count(*) from public.subscriptions where user_id = '<USER_ID>';
```

### 1.2 จดก่อนเริ่ม

- Device model / Android version:
- Build / commit:
- id ของ A ก่อนลบ:
- id ของ B:

---

## 2. เตรียมข้อมูล

1. ติดตั้งใหม่ เปิดแอปแบบ Guest สร้าง Project `T9 GUEST` พร้อม Task หนึ่งงาน
2. ถ้ามี B: เข้าสู่ระบบด้วย B เลือก **ใช้บัญชีโดยไม่เชื่อมข้อมูล** สร้าง Project `T9 USER B` กด **ซิงก์ตอนนี้** รอสำเร็จ แล้วออกจากระบบ
3. เข้าสู่ระบบด้วย A เลือก **ใช้บัญชีโดยไม่เชื่อมข้อมูล** สร้างข้อมูลครบสี่ชนิด: Project `T9 USER A`, Task, Event และ Subscription ลบ Task หนึ่งงานเพื่อให้มีแถว soft delete
4. กด **ซิงก์ตอนนี้** รอจนสำเร็จ
5. รัน SQL หัวข้อ 1.1 ด้วย id ของ A ต้องได้ทุกตารางมากกว่า 0

**ผลเตรียมข้อมูล:** [ ] PASS / [ ] FAIL

---

## 3. Scenario 1 — ใครเห็นปุ่ม และออฟไลน์ใช้ไม่ได้

1. ออกจากระบบให้เป็น Guest เปิด ตั้งค่า → บัญชี
2. เข้าสู่ระบบด้วย A อีกครั้ง เปิด ตั้งค่า → บัญชี
3. เปิดโหมดเครื่องบิน ปิดแอปให้สนิท แล้วเปิดใหม่ (session จะเป็นออฟไลน์) เปิด ตั้งค่า → บัญชี
4. ปิดโหมดเครื่องบิน กลับเข้าแอป รอสักครู่ แล้วเปิดแผงบัญชีใหม่

### Expected

- [ ] ขั้น 1: Guest ไม่เห็นแถว **ลบบัญชี**
- [ ] ขั้น 2: เห็นแถว **ลบบัญชี** สีแดง ใต้ข้อความว่า "ลบบัญชีและข้อมูลของบัญชีนี้ถาวร"
- [ ] ขั้น 3: แถวยังอยู่ แต่บอกว่า "ออฟไลน์อยู่ ต้องเชื่อมต่ออินเทอร์เน็ตก่อนจึงจะลบบัญชีได้" และแตะแล้วไม่มีอะไรเปิด
- [ ] ขั้น 4: กลับมาออนไลน์แล้วแถวกดได้อีกครั้ง

**ผล Scenario 1:** [ ] PASS / [ ] FAIL

---

## 4. Scenario 2 — ยกเลิกทุกขั้นไม่ลบอะไร และส่งออกจากขั้นตอนนี้ได้

1. แตะ **ลบบัญชี** ตรวจหน้าอธิบาย แล้วแตะ **ยกเลิก**
2. แตะ **ลบบัญชี** อีกครั้ง แตะ **ส่งออกข้อมูล** เลือกที่บันทึก แล้วยืนยัน
3. แตะ **ต่อไป** ติ๊กช่อง "ฉันเข้าใจว่าบัญชีและข้อมูลจะถูกลบถาวร" แล้วแตะ **ย้อนกลับ** แล้ว **ยกเลิก**
4. แตะ **ลบบัญชี** แตะ **ต่อไป** แล้วปัด sheet ลงเพื่อปิด

### Expected

- [ ] หน้าอธิบายแยก "สิ่งที่จะถูกลบถาวร" กับ "สิ่งที่ไม่ถูกลบ" ชัดเจน และมีกล่อง "เก็บสำเนาไว้ก่อนไหม?"
- [ ] ขั้น 2: บันทึกไฟล์ JSON ได้จริง เห็น "ส่งออกข้อมูลแล้ว" เปิดไฟล์แล้วมี `T9 USER A` และไม่มี `T9 GUEST` หรือ `T9 USER B`
- [ ] ขั้นยืนยัน ปุ่ม **ลบบัญชีถาวร** กดไม่ได้จนกว่าจะติ๊กช่อง
- [ ] หลังทุกขั้น ยังเข้าสู่ระบบเป็น A และข้อมูลของ A ยังอยู่ครบ
- [ ] SQL หัวข้อ 1.1 ของ A ยังได้จำนวนเท่าเดิม

**ผล Scenario 2:** [ ] PASS / [ ] FAIL

---

## 5. Scenario 3 — server ไม่ยืนยัน ข้อมูลไม่หาย แล้วลองอีกครั้งได้

1. เปิดขั้นตอนลบจนถึงขั้นยืนยัน ติ๊กช่องยืนยัน
2. เปิดโหมดเครื่องบินจาก quick settings โดยไม่ออกจากแอป
3. แตะ **ลบบัญชีถาวร**

### Expected

ยอมรับได้สองแบบ ขึ้นกับว่า Android ทำให้แอป resume ตอนดึง quick settings หรือไม่:

- [ ] แบบ ก: เห็น "ลบบัญชีไม่สำเร็จ บัญชีและข้อมูลยังอยู่ครบ กรุณาตรวจสอบอินเทอร์เน็ตแล้วลองอีกครั้ง" และปุ่มเปลี่ยนเป็น **ลองอีกครั้ง**
- [ ] แบบ ข: ปุ่มกดไม่ได้ และเห็นข้อความว่าออฟไลน์อยู่
- [ ] ทั้งสองแบบ: ยังเข้าสู่ระบบเป็น A, ข้อมูลของ A บนเครื่องอยู่ครบ, ไม่มี error ภาษาอังกฤษหรือข้อความจาก SDK
- [ ] ปิดโหมดเครื่องบินแล้ว SQL ของ A ยังได้จำนวนเท่าเดิม

**ผล Scenario 3:** [ ] PASS / [ ] FAIL

---

## 6. Scenario 4 — ลบสำเร็จบน Supabase จริง

1. ปิดโหมดเครื่องบิน กลับเข้าแอป รอให้ออนไลน์
2. เปิดขั้นตอนลบจนถึงขั้นยืนยัน ติ๊กช่องยืนยัน แตะ **ลบบัญชีถาวร** (หรือ **ลองอีกครั้ง**)

### Expected บนเครื่อง

- [ ] ระหว่างลบเห็น "กำลังลบบัญชี…" และปุ่มกดไม่ได้
- [ ] sheet ปิดเอง แผงบัญชีเป็น Guest พร้อมข้อความ "ลบบัญชีแล้ว ตอนนี้ใช้แอปแบบ Guest"
- [ ] ไม่มีข้อความ "เซสชันของบัญชีนี้สิ้นสุดแล้ว" โผล่ตามมา
- [ ] Space แสดง `T9 GUEST` และไม่แสดงอะไรของ A
- [ ] ถ้ามี B: เข้าสู่ระบบด้วย B แล้วเห็น `T9 USER B` ครบ จากนั้นออกจากระบบ

### Expected บน Supabase

- [ ] `auth.users` ไม่มี id เดิมของ A แล้ว
- [ ] SQL หัวข้อ 1.1 ด้วย id เดิมของ A ได้ 0 ทุกตาราง
- [ ] SQL ด้วย id ของ B ได้จำนวนเท่าเดิม

**ผล Scenario 4:** [ ] PASS / [ ] FAIL

---

## 7. Scenario 5 — เข้าสู่ระบบด้วย Google เดิมได้บัญชีใหม่ที่ว่าง

1. แตะ **เข้าสู่ระบบด้วย Google** เลือก Google account A เดิม
2. แอปถามเรื่องข้อมูล Guest เลือก **ใช้บัญชีโดยไม่เชื่อมข้อมูล**

### Expected

- [ ] หน้าเลือกบัญชี Google เปิดให้เลือก ไม่ข้ามไปใช้บัญชีเดิมเอง
- [ ] เข้าสู่ระบบสำเร็จ Space ว่าง ไม่มี `T9 USER A` กลับมา
- [ ] `auth.users` มีแถวของอีเมล A ที่ id ใหม่ ไม่ตรงกับ id เดิม
- [ ] กด **ซิงก์ตอนนี้** สำเร็จ และ SQL ด้วย id ใหม่ได้ 0 ทุกตาราง

**ผล Scenario 5:** [ ] PASS / [ ] FAIL

---

## 8. Scenario 6 — เครื่องอื่นที่เข้าสู่ระบบบัญชีเดียวกัน (ถ้ามีเครื่อง B)

1. ก่อน Scenario 4 ให้เครื่อง B เข้าสู่ระบบด้วย A และซิงก์ให้เห็น `T9 USER A`
2. หลังลบบนเครื่อง A แล้ว เปิดแอปบนเครื่อง B ใหม่หรือพับแล้วกลับมา

### Expected

- [ ] เครื่อง B กลับเป็น Guest และบอกว่าเซสชันสิ้นสุด ตาม spec-auth
- [ ] เครื่อง B ไม่แสดง `T9 USER A` อีก
- [ ] แอปไม่ crash และใช้แบบ Guest ต่อได้

ข้อจำกัดที่รู้อยู่แล้ว: แถวของ A ที่ซิงก์ลงเครื่อง B ไว้ยังค้างอยู่ในฐานข้อมูลของเครื่องนั้นโดยไม่มีใครเห็น ตาม Out of Scope ใน [spec.md](spec.md)

**ผล Scenario 6:** [ ] PASS / [ ] FAIL / [ ] N/A

---

## 9. Scenario 7 — TalkBack, ตัวอักษรใหญ่ และลดการเคลื่อนไหว

ทำซ้ำขั้นตอนลบตั้งแต่แตะแถวจนถึงขั้นยืนยัน (ไม่ต้องลบจริง) สามรอบ:

1. เปิด TalkBack
2. ตั้งขนาดตัวอักษรของระบบใหญ่สุด
3. เปิด "นำภาพเคลื่อนไหวออก" ใน Accessibility

### Expected

- [ ] TalkBack อ่านแถว "ลบบัญชี" เป็นปุ่ม อ่านหัวข้อ "สิ่งที่จะถูกลบถาวร" และ "ยืนยันการลบบัญชี" เป็นหัวข้อ
- [ ] TalkBack อ่านช่องยืนยันพร้อมสถานะติ๊ก/ไม่ติ๊ก และบอกว่าปุ่ม **ลบบัญชีถาวร** ปิดอยู่จนกว่าจะติ๊ก
- [ ] ตัวอักษรใหญ่สุด เนื้อหาเลื่อนได้ ไม่มีข้อความถูกตัดหรือคำหักกลางคำ ปุ่มล่างยังกดได้
- [ ] ลดการเคลื่อนไหว เปลี่ยนขั้นทันทีและไม่สั่นตอนแตะ

**ผล Scenario 7:** [ ] PASS / [ ] FAIL

---

## 10. หลักฐานอัตโนมัติที่ผ่านแล้ว

| เรื่อง | เทสต์ |
| --- | --- |
| ลบเฉพาะแถวของ User นั้นรวม soft delete และ sync cursor บน drift จริง | `test/features/auth/data/drift_local_account_data_repository_test.dart` |
| RPC ล้มแล้ว session และ identity ไม่ถูกแตะ, สำเร็จแล้วล้าง session บนเครื่อง | `test/features/auth/data/supabase_auth_repository_test.dart` group `deleteAccount` |
| ลำดับ cubit: สำเร็จ, เครือข่ายล้ม, server error, ออฟไลน์, Guest, ล้างในเครื่องไม่ครบ | `test/features/auth/presentation/auth_cubit_test.dart` group `deleteAccount` |
| รอซิงก์ที่วิ่งอยู่จบก่อนเรียก server และไม่มีซิงก์หลังลบ | `test/features/sync/auto_sync_coordinator_test.dart` |
| DI จริง + drift จริง: Guest และ User อื่นอยู่ครบ ไม่มี push หลังลบ | `test/features/auth/presentation/delete_account_app_test.dart` |
| UI ทุกขั้น ยกเลิกแต่ละขั้น semantics ตัวอักษรใหญ่ ลดการเคลื่อนไหว | `test/features/auth/presentation/delete_account_widgets_test.dart` |
| `delete_my_account()` ลบเฉพาะผู้เรียกและ cascade บน Postgres | `supabase/tests/database/phase2_foundation.test.sql` (Ticket 02) |

## 11. ถ้า FAIL

- จด scenario, ขั้นตอน, ข้อความบนจอ และเวลา
- ห้ามลบหรือแก้แถวใน Supabase ก่อนเก็บผล SQL
- ถ้าบัญชีถูกลบบน cloud แต่เครื่องยังเป็น User ให้จับภาพแผงบัญชีและ `adb logcat` ช่วงนั้นไว้ก่อนปิดแอป
