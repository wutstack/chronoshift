# 10: ข้อมูลไอคอนบริการ — schema, sync, export และ catalog

**What to build:** เพิ่มช่อง `icon` ให้ Subscription ตั้งแต่ Drift ถึง Supabase ให้ซิงก์และ export/import ได้ และทำ catalog บริการที่คนไทยใช้บ่อยในชั้น domain พร้อมการจับคู่ชื่อ ticket นี้ยังไม่มี UI (ไอคอนบนจอมาใน 11)

**Blocked by:** —

**Status:** done (2026-12-06) — เหลือดูผล workflow `ci` หลัง push branch

- [x] `Subscription.icon` (`String?`) เป็น key ของ catalog หรือ `null`
- [x] Drift: `subscriptions.icon TEXT NULL` และ `schemaVersion` 8 ตามกติกาใน `docs/NEXT.md` ครบ 4 ข้อ: snapshot ใหม่ใน `drift_schemas/`, regenerate `test/core/database/generated_migrations/`, migration test ที่พิสูจน์ว่าข้อมูลเดิมรอด และพิสูจน์ว่าถอด migration step แล้วเทสต์แดง
- [x] Supabase: migration ใหม่ใน `supabase/migrations/` เพิ่มคอลัมน์ `icon text null`, เทสต์ pgTAP ของคอลัมน์และ RLS เดิมยังผ่าน วิธีตรวจและ deploy ตาม `docs/supabase-deployment.md`
- [x] sync ส่งและรับ `icon` (`supabase_sync_remote.dart`) contract test ของ sync ผ่าน (`npx --yes supabase db reset` ก่อนรันในเครื่อง)
- [x] export เป็น `version` 2 ที่มี `icon` ส่วน import รับทั้งรุ่น 1 (ไอคอนเป็น `null`) และรุ่น 2 เทสต์ไฟล์ทั้งสองรุ่น
- [x] catalog ในชั้น domain (Dart ล้วน): key, ชื่อ, ชื่อเรียกอื่น, สีแบรนด์, ตัวอักษร, สีตัวอักษร, หมวดตั้งต้น ครบ 25 บริการตาม `spec.md` ตัวอักษรบนสีแบรนด์ผ่าน 3:1 (ตัวอักษรใหญ่หนา) มีเทสต์
- [x] จับคู่ชื่อ: ไม่สนตัวพิมพ์ ช่องว่าง และเครื่องหมาย เทียบกับชื่อและชื่อเรียกอื่น รวมชื่อไทยที่ใช้บ่อย คืน `null` เมื่อไม่ตรง และ key ที่ไม่รู้จักหาไม่เจอแบบไม่ล้ม
- [x] อัปเดต `docs/supabase-deployment.md` ถ้าขั้นตอน deploy เปลี่ยน — เพิ่มหัวข้อ "Deploy order" (migration ต้องขึ้นโปรเจกต์จริงก่อนลงแอปที่ส่ง `icon`)
- [ ] `flutter analyze` สะอาด · tests ผ่าน · coverage ≥ 80% · workflow `ci` ทั้งสอง job ผ่าน — ทุกข้อผ่านในเครื่องรวม pgTAP และ contract test กับ Supabase ในเครื่อง ยังไม่ได้ push จึงยังไม่มีผล CI

**สิ่งที่ทำ:**

- `Subscription.icon` เป็น `String?` ไม่ใช่ enum: key ที่แอปรุ่นนี้ไม่รู้จัก (ซิงก์หรือนำเข้าจากแอปที่ใหม่กว่า) ต้องเก็บและส่งต่อได้โดยไม่ล้ม ทั้ง Drift และ Supabase จึงไม่มี CHECK ของค่า `serviceIconOf(key)` คืน `null` ให้ key ที่ไม่รู้จัก จอใน ticket 11 แสดงเป็นตัวอักษรแทน
- migration v8 เพิ่มคอลัมน์เฉพาะเมื่อ `from >= 4` (ตาราง subscriptions เกิดที่ v4 ถ้าย้ายจาก v1–v3 ตารางถูกสร้างด้วย shape ปัจจุบันที่มี `icon` อยู่แล้ว) และไม่ตั้ง `sync_pending` ใหม่ เพราะค่าบน cloud ก็เป็น `null` อยู่แล้ว
- `SubscriptionRepository.create` และ `CreateSubscription` รับ `icon` แล้ว ส่วน `update` ส่งค่าทั้งแถวอยู่แล้ว ฟอร์มเดิมแก้ผ่าน `copyWith` จึงไม่ลบไอคอนที่มี แต่ `SubscriptionsCubit.create` กับ `openSubscriptionSheet` ยังไม่ส่ง `icon` (เป็นงานของ ticket 11)
- sync: `SyncProject.icon` ส่งขึ้นใน upsert และอ่านกลับตอน pull ล้างไอคอน (`null`) ก็ส่งเป็น `null` ไปทับบน cloud แอปรุ่นก่อน v8 ไม่ส่งช่องนี้ upsert ของ PostgREST จึงไม่ลบค่าที่เครื่องใหม่ตั้งไว้ (pgTAP มีเคส insert ไม่มี icon)
- export เขียน `version` 2 พร้อม `"icon"` ทุกแถว (รวม `null`) import รับ `{1, 2}` (`importableExportVersions`): รุ่น 1 ไม่อ่านช่อง `icon` แม้มี รุ่น 2 รับข้อความที่ไม่ว่างหรือ `null` (ไม่มีช่อง = `null`) ปฏิเสธทั้งไฟล์เมื่อเป็นชนิดอื่นหรือข้อความว่าง รุ่นที่ใหม่กว่าแอปถูกปฏิเสธเหมือนเดิม
- catalog อยู่ที่ `lib/features/sub/domain/service_icon.dart`: `serviceIconCatalog` (25 รายการ เรียงตามกลุ่มและลำดับใน artboard), `ServiceIcon` (key, ชื่อ, ชื่อเรียกอื่น, กลุ่ม, หมวดตั้งต้น, ตัวอักษร, สีแบรนด์, สีตัวอักษร เป็น ARGB `int` เพราะชั้นนี้ไม่รู้จัก `Color`), `ServiceIconGroup` (5 กลุ่มของตัวเลือกไอคอน ใส่ไว้เพราะเป็นข้อมูลของ catalog กลุ่มไม่ตรงกับหมวดทุกตัว เช่น Xbox อยู่ "เกมและอื่น ๆ" แต่หมวดคือบันเทิง), `serviceIconOf(key)`, `matchServiceIcon(name)` และ `normalizeServiceName(name)`
- สีและตัวอักษรตาม artboard "เลือกไอคอนบริการ" ตัวอักษรเข้มคือ `0xFF0D0D12` เท่ากับ `inkOnAccent` ตัวที่ contrast ต่ำสุดคือ iCloud+ ขาวบน `#3693F3` (3.17:1) และ ChatGPT Plus ขาวบน `#10A37F` (3.20:1) ผ่านเกณฑ์ตัวอักษรใหญ่หนาแต่ไม่ถึง 4.5:1 ticket 11 จึงต้องใช้ตัวอักษรใหญ่หนาบนไอคอนเท่านั้น
- จับคู่ชื่อแบบ "ตรงทั้งคำ" หลังตัดทุกอย่างที่ไม่ใช่ตัวอักษร/combining mark/ตัวเลข (`[^\p{L}\p{M}\p{N}]`) และทำเป็นตัวพิมพ์เล็ก สระบนล่างและวรรณยุกต์ไทยเป็น combining mark จึงไม่ถูกตัด ไม่จับคู่แบบขึ้นต้นเหมือน เพราะฟอร์มใน ticket 11 จะใส่ไอคอนให้ระหว่างพิมพ์ "Net" ยังไม่ควรเป็น Netflix ชื่อเรียกอื่นรวมชื่อไทยที่ใช้บ่อย ("เน็ตฟลิกซ์", "สปอติฟาย", "ไลน์") และชื่อสั้น ("Disney+", "HBO Max", "Office 365", "ChatGPT") เทสต์บังคับว่าไม่มีชื่อใดชนกันข้ามบริการ
- ข้อสังเกตจากดีไซน์ (ไม่ได้แก้): YouTube Premium กับ YouTube Music เป็น "Y" ขาวบนแดง `#FF0000` เหมือนกันทุกอย่าง Gemini กับ Google One เป็น "G" ขาวบน `#4285F4` เหมือนกัน แยกได้ด้วยชื่อข้างไอคอนเท่านั้น Notion และ CapCut Pro เป็นพื้นขาว/เกือบขาว บนพื้นสว่างของแอปจะกลืน ticket 11 ต้องมีขอบให้ไอคอน

**หลักฐาน (2026-12-06):**

- `flutter analyze`: No issues found · `flutter test --coverage --timeout 60s`: +1804 ~2 All tests passed (สองตัวที่ข้ามคือ contract test ที่ต้องมี Supabase) · `dart run tool/check_coverage.dart`: 97.1% ไฟล์ใหม่และบรรทัดที่เพิ่มไม่มีบรรทัดที่ขาด (`service_icon.dart` 13/13, `drift_export_repository.dart` 94/94, `subscription_repository_impl.dart` 78/78 บรรทัดที่ขาดใน `drift_import_repository.dart` และ `project_sync_service.dart` เป็นของเดิมทั้งหมด)
- Drift: `drift_schemas/drift_schema_v8.json` ต่างจาก v7 แค่คอลัมน์ `icon` ของ `subscriptions` · migration test 7 ตัวผ่าน (v1–v6 ย้ายมาถึง v8 + เคสใหม่ v7 → v8 ที่ตรวจทุกช่องของแถว Guest/User/tombstone ว่ารอด, `icon` เป็น `null`, `sync_pending` ไม่เปลี่ยน)
  - ถอด `addColumn(subscriptions, subscriptions.icon)`: 4 เทสต์แดง (v4, v5, v6, v7: `Schema does not match … comparing icon`)
  - ถอดเงื่อนไข `from >= 4`: 3 เทสต์แดง (v1, v2, v3: `duplicate column name: icon`)
- Supabase ในเครื่อง (`npx --yes supabase` 3.5.0): `db reset` ใช้ทั้งสอง migration ได้ · `test db`: Files=2, Tests=55, Result: PASS (40 เดิม + 15 ใหม่ใน `subscription_icon.test.sql`: คอลัมน์ ชนิด ไม่บังคับ ไม่มีค่าตั้งต้น เขียน/อ่านของตัวเอง insert แบบไม่มี icon ได้ `null` key ที่ไม่รู้จักผ่าน LWW ข้ามค่าเก่า อ่าน/แก้ของอีกคนไม่ได้) · ถอด migration ใหม่แล้ว `db reset` + `test db`: Result: FAIL (Failed 15/15)
- contract test (`supabase_sync_remote_contract_test.dart` กับ Supabase ในเครื่องหลัง `db reset`): +2 All tests passed เคสใหม่ตรวจว่า push `icon: 'netflix'` แล้ว pull ได้ `netflix` และ push ที่ใหม่กว่าโดยไม่มีไอคอนแล้ว pull ได้ `null` · ถอด `icon: j['icon']` ออกจาก `_fromJson`: `Expected: 'netflix' Actual: <null>`
- พิสูจน์ว่าเทสต์ใหม่จับได้จริง (แก้ทีละข้อแล้วรันไฟล์เทสต์ของมัน ทุกข้อแดง): sync ไม่ส่ง icon / ไม่รับ icon · export ไม่เขียน icon · import อ่าน icon ในรุ่น 1 / ไม่เก็บ icon / รับข้อความว่าง / รับแค่รุ่น 2 · repository ไม่เขียน / ไม่อ่าน icon · use case ไม่ส่ง icon · ตัด combining mark ทิ้ง · ไม่ตัดช่องว่าง · สนตัวพิมพ์ · จับคู่แบบขึ้นต้นเหมือน · ไม่ใช้ชื่อเรียกอื่น · เปลี่ยนสี ChatGPT Plus เป็นสีที่ไม่ถึง 3:1

**อ้างอิง:** `spec.md` หัวข้อ Sub (ไอคอนบริการ) · ADR-0009 · `docs/adr/0005-sync-soft-delete-lww-server-cursor.md` · `docs/done-tickets/syncrls-tickets/` 02, 04, 07, 08
