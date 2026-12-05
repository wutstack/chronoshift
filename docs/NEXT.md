# ต้องทำอะไรต่อ

อัปเดตล่าสุด: 2026-12-05 · HEAD ตอนเขียน: `254e8a3` (`main`)

อ่านไฟล์นี้ก่อนถ้ากลับมาแล้วจำไม่ได้ว่าค้างอยู่ตรงไหน

## สรุปสั้น

ticket **ทุกชุดปิดครบทุกใบ** และย้ายไปไว้ใน `docs/done-tickets/` แล้ว ตอนนี้ยังไม่มีชุดที่เปิดอยู่

ชุดล่าสุดคือ **Today (หน้าแรก) + ปรับหน้าตาทั้งแอป** ที่ `docs/done-tickets/today-tickets/` (ADR-0008) ปิดครบทั้ง 4 ใบ ทำบน `main` โดยตรง (`today-home` ถูก merge แล้ว)
02–04 ผ่าน Android smoke (02 วันที่ 2026-12-04, 03 และ 04 วันที่ 2026-12-05)
**ดีไซน์หน้าตายังไม่ผ่านการอนุมัติ** ค่าที่เป็นดีไซน์ชั่วคราวทั้งหมดอยู่ใน `core/theme` รายการอยู่ที่ ADR-0008 หัวข้อ "ค่าที่เป็นดีไซน์ชั่วคราว" และต้นไฟล์ `lib/core/theme/app_tokens.dart`

| ชุดงาน | ticket | สถานะ |
|---|---|---|
| v1 — สาม Lens, ตั้งค่า, a11y | `docs/done-tickets/tickets/` 14 ใบ | โค้ดครบ · DoD บนเครื่องจริงยังไม่ครบ (ดูด้านล่าง) |
| Auth/Account | `docs/done-tickets/auth-tickets/` 01–06 | done ทุกใบ |
| Phase 2 foundation — Sync/RLS → Export/Import → Delete Account | `docs/done-tickets/syncrls-tickets/` 01–09 | done ทุกใบ ผ่าน Android smoke แล้ว ใบสุดท้าย (09 ลบบัญชี) ผ่าน 2026-12-04 |
| Today (หน้าแรก) + ปรับหน้าตา | `docs/done-tickets/today-tickets/` 01–04 | done ทุกใบ (02–04 ผ่าน Android smoke) · ดีไซน์ชั่วคราว ยังไม่อนุมัติ |

งานที่เข้ามาหลังปิด ticket 08 (ต.ค.–ธ.ค.): redesign Space และ polish Time/Sub/ตั้งค่า/บัญชี
(`2935485`, `f605933`), ลบบัญชี (`9f172f9`), แก้ปัญหาเปิดแอปตอนออฟไลน์แล้วซิงก์ล้ม (`92089c2`),
ให้ TalkBack อ่านหัวข้อเป็นหัวข้อ (`3d0b22c`), ร่าง PRD (`48bf3de`)
และบน branch `today-home`: วางแผน Today (`840d65a`), กติกา Today ในชั้น domain (`50e62d9`),
Lens Today + แถบล่างสี่ช่อง พร้อมแก้เกณฑ์ความกว้างทั้งแอปให้ใช้ได้กับตัวอักษรขยายแบบไม่เป็นเส้นตรงของ Android 14+

## ด่วน — CI บน `main` แดงมาตั้งแต่ 2026-09-29

workflow `ci` มีสอง job:

- `analyze-and-test` **ผ่าน** — 964 เทสต์ผ่าน ข้าม 2, coverage 95.2% (run `47171862142` ที่ `debad20`)
- `database-tests` **ล้มทุกรอบ** ตั้งแต่ `d8ccae6` (syncrls ticket 03) จนถึง HEAD
  pgTAP ผ่าน แต่ step `Run SyncRemote contract against local Supabase` ล้มทั้ง 2 เทสต์ใน
  `test/features/sync/supabase_sync_remote_contract_test.dart`:

  ```
  'package:gotrue/src/gotrue_client.dart': Failed assertion: line 478 pos 7: '_asyncStorage != null':
  You need to provide asyncStorage to perform pkce flow.
  GoTrueClient.signUp  ←  _authenticate (supabase_sync_remote_contract_test.dart:12)
  ```

**ยืนยันแล้ว:** ล้มด้วย assertion เดียวกันทั้ง 3 รอบที่สุ่มเปิดดู (`d8ccae6`, `09cedf1`, `0bad987`)

**ข้อสันนิษฐาน (ยังไม่ได้ลอง):** เทสต์สร้าง `SupabaseClient(_url, _anonKey)` ตรง ๆ โดยไม่ส่ง
`asyncStorage` ขณะที่ gotrue ใช้ PKCE เป็นค่าเริ่มต้น จึงไปสะดุด assertion ตอน `signUp`
ทางที่น่าลองคือให้ client ในเทสต์ใช้ implicit flow
(`authOptions: const AuthClientOptions(authFlowType: AuthFlowType.implicit)`)

**ผลกระทบ:** เอกสาร smoke ของ syncrls ticket 03 และ 04 อ้างว่า contract test นี้พิสูจน์ batch fallback
และการ reject รายแถวบน Supabase จริง แต่ใน CI เทสต์นี้ยังไม่เคยผ่านเลย ยังไม่รู้ว่าเคยรันผ่านในเครื่องหรือไม่
แก้แล้วให้บันทึกเคสลง `docs/troubleshooting/`

ตรวจซ้ำ:

```
gh run list --limit 5
gh run view <run-id> --log-failed
```

รันในเครื่องผ่าน Git Bash (ต้องเปิด Docker Desktop) ใช้คำสั่งเดียวกับ step ใน `.github/workflows/ci.yml`:

```
npx --yes supabase start
eval "$(npx --yes supabase status -o env)"
flutter test test/features/sync/supabase_sync_remote_contract_test.dart \
  --dart-define=SUPABASE_TEST_URL="$API_URL" --dart-define=SUPABASE_TEST_ANON_KEY="$ANON_KEY"
```

## Definition of Done ของ v1 — ผ่านบน AVD แล้ว

จำลองการใช้งานหนึ่งวันบน Pixel_10_Pro AVD เมื่อ 2026-12-05 ผลและวิธีตรวจอยู่ที่ [`docs/done-tickets/tickets/v1-dod-android-smoke.md`](done-tickets/tickets/v1-dod-android-smoke.md)

| ข้อ | สถานะ |
|---|---|
| `flutter analyze` สะอาด + coverage ≥ 80% ใน CI | ✅ job `analyze-and-test` ผ่าน (1049 เทสต์, 95.7%) — แต่ workflow ทั้งตัวแดงเพราะ `database-tests` |
| ติดตั้งบน Android ใช้ได้ทั้งวันแบบออฟไลน์ ข้อมูลอยู่ครบ | ✅ บน AVD ออฟไลน์ทั้งวัน ข้อมูลครบหลัง force-stop, หลัง Android ฆ่าแอปตอนอยู่เบื้องหลัง และหลังเครื่องปิดสนิทแล้วบูตใหม่ · ยังไม่ได้ลองบนโทรศัพท์จริงและโหมด User |
| สาม Lens อ่านข้อมูลชุดเดียวกันและอัปเดตตามกัน | ✅ เพิ่ม/แก้/ติ๊ก/ลบจาก Lens หนึ่งแล้วอีก Lens เห็นทันที |
| ไม่มี overflow ที่ตัวอักษร 1.0 และ 1.3 เท่า | ✅ ทุกจอรวมส่วนที่ต้องเลื่อน ฟอร์ม และแผงตั้งค่า |
| ธีมสว่าง/มืดถูกทั้งสองโหมด และจำค่าข้ามการเปิดแอป | ✅ "มืด", "สว่าง" และ "ตามระบบ" ยังอยู่หลังเปิดแอปใหม่ |

ส่วนที่เหลือเป็นของเจ้าของงาน: ใช้จดงานจริงบนโทรศัพท์ของตัวเองแล้วดูว่าติดตรงไหน และตัดสินใจข้อสังเกต 3 ข้อจากรอบนี้
(ยอดตัดเงินเดือนนี้ลดลงหลังวันตัดเงิน, บริการ "ต่ออัตโนมัติ" ไม่เลื่อนรอบบิลเอง, มุมมองวันของ Time ไม่เปลี่ยนวันตอนเที่ยงคืน)

## ขั้นต่อไป — ตามลำดับ

1. **ทำ CI ให้เขียว** (หัวข้อด่วนด้านบน) — ตราบใดที่ CI แดงอยู่ตลอด regression ใหม่จะจมหายไปกับความแดงเดิม
2. **ใช้จริงบนโทรศัพท์ของตัวเองและตัดสินใจข้อสังเกตจาก DoD** — ส่วนที่ทดสอบได้ผ่านบน AVD แล้ว
   (`docs/done-tickets/tickets/v1-dod-android-smoke.md`) ไม่เจอบั๊ก เหลือการใช้จดงานจริงตอนเป็น Guest และ User
   ซึ่ง AVD ทำแทนไม่ได้ และข้อสังเกต 3 ข้อท้ายเอกสารนั้นว่าจะแก้หรือปล่อยตาม spec
   เหตุผลที่คุ้ม: บั๊กหลายตัวที่ผ่านมา (`90d7a36` นัดหมายไม่โผล่ในมุมมองวัน, `701d744` ชิปใน picker เพี้ยน,
   `92089c2` เปิดแอปออฟไลน์แล้วซิงก์ล้ม) เจอจากการใช้จริงหรือจาก smoke ทั้งหมด เทสต์ทั้งชุดจับไม่ได้
   **เจอบั๊ก → แก้และอัปเดต ticket ที่เกี่ยวกับบั๊กนั้น · ไม่เจอ → v1 จบ**
3. **ตัดสินใจ 4 ข้อใน `docs/PRD.md` ข้อ 11** — เป้าหมายรอบหน้า (คุณภาพ MVP บน Android หรือซิงก์ข้ามเครื่อง),
   แจ้งเตือนทำเลยหรือรอ, ชื่อบนสโตร์, onboarding หรือแค่ empty state
4. **เขียน spec และ ticket ของเฟสถัดไป** (Today เขียนแล้วที่ `docs/done-tickets/today-tickets/` และเสร็จครบแล้ว) ใช้รูปแบบเดียวกับ `docs/spec-v1.md` / `docs/done-tickets/syncrls-tickets/spec.md`
   (Problem Statement, User Stories, Implementation Decisions, Testing Decisions, Out of Scope)
   แล้วแตกเป็น ticket ที่มี `Blocked by` กระบวนการนี้ใช้ได้ผลมาแล้ว 29 ใบ
   ทำข้อ 2 ก่อน — ถ้าใช้จริงแล้วเจอว่าดีไซน์บางอย่างไม่เวิร์ค สิ่งที่ควรอยู่ในเฟสถัดไปก็จะเปลี่ยนตาม

## ทำก่อนปล่อยให้คนอื่นใช้ / ขึ้น Play Store

- **release ยังเซ็นด้วย debug key** — `android/app/build.gradle.kts:34` ยังมี TODO ค้างอยู่
  อัปขึ้น Play Store ไม่ได้ ถ้าเปลี่ยนไปใช้ key จริงทีหลัง เครื่องที่ลงตัวเก่าไว้ต้องถอนแล้วลงใหม่ ข้อมูลในเครื่องจะหาย
  และต้องอัปเดต SHA-1 ใน Google Android OAuth client ให้ตรงกับ key ใหม่ ไม่งั้น Google sign-in จะใช้ไม่ได้
  (ดู `docs/done-tickets/auth-tickets/06-auth-accessibility-release-verification-android-smoke.md`)
- **Terms/Privacy ยังไม่มีปลายทางจริง** และยังไม่มี **web URL สำหรับขอลบบัญชี** ซึ่ง Play policy บังคับ
  (Out of Scope ของ `docs/spec-auth.md` และ `docs/done-tickets/syncrls-tickets/spec.md`)
- **CI ไม่บิลด์ APK** — `.github/workflows/ci.yml` มีแค่ analyze/test/coverage และ database tests
  โค้ดที่คอมไพล์เป็นแอปไม่ได้จึงยังผ่าน CI ได้ ควรเพิ่ม `flutter build apk --debug`
- **`kotlin.incremental=false`** — `android/gradle.properties:12` ใส่ไว้แก้ `compileDebugKotlin`
  ที่ล้มทุกครั้ง ลองเอาออกเป็นระยะว่า Kotlin แก้ปัญหาแล้วหรือยัง (กระทบแค่ความเร็วบิลด์)

## เลื่อนออกไปโดยตั้งใจ

ยังไม่มี spec รวมของเฟสถัดไป มีแต่รายการที่ถูกเลื่อนกระจายอยู่ตามเอกสารต่าง ๆ:

- `docs/spec-v1.md` หัวข้อ **Out of Scope** ที่ยังไม่ได้ทำ — แจ้งเตือน, iOS, หลายสกุลเงิน, ลาก Gantt, voice input, หลายภาษา
- `docs/done-tickets/syncrls-tickets/spec.md` หัวข้อ **Out of Scope** — Supabase Realtime, sync สำหรับ Guest,
  ล้าง tombstone, keep-alive กัน Supabase free tier pause, export แบบ CSV และ backup อัตโนมัติ, iOS/Web/desktop
- `docs/spec-auth.md` — Google Auth บน iOS/Web/macOS/Windows
- `docs/adr/0003` แจ้งเตือน
- `docs/PRD.md` ข้อ 8 — ข้อเสนอลำดับเฟส (Phase 0–3) สำหรับรายการเหล่านี้

## กติกาที่ต้องจำถ้าแก้ฐานข้อมูล

**Drift (ในเครื่อง)** — ตอนนี้ `schemaVersion` = 7 ตั้งแต่ `7d6d6d8` เป็นต้นมา ทุกครั้งที่ bump `schemaVersion` **ต้องมาพร้อม**:

1. snapshot ใหม่ใน `drift_schemas/` (ดูวิธีใน `drift_schemas/README.md`)
2. regenerate `test/core/database/generated_migrations/`
3. migration test ที่พิสูจน์ว่าข้อมูลเดิมรอด
4. พิสูจน์ว่าเทสต์จับได้จริง — ถอด migration step ออกแล้วเทสต์ต้องแดง

`onUpgrade` เป็น explicit mapping (`if (from < N)`) ไม่ใช่ loop `allTables` แล้ว
จึงรองรับ `addColumn` / `createIndex` ได้ ไม่ใช่แค่เพิ่มตารางใหม่

**Supabase (cloud)** — schema อยู่ใน `supabase/migrations/` เทสต์ pgTAP อยู่ใน `supabase/tests/database/`
Drift v7 ยังเป็น canonical model วิธีตรวจในเครื่องและ deploy อยู่ที่ `docs/supabase-deployment.md`
เหตุผลของกลไก sync (soft delete, LWW, server cursor) อยู่ที่ `docs/adr/0005-sync-soft-delete-lww-server-cursor.md`
