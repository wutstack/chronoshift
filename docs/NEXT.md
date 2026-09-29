# ต้องทำอะไรต่อ

อัปเดตล่าสุด: 2026-09-12 · HEAD ตอนเขียน: `73a4900`

อ่านไฟล์นี้ก่อนถ้ากลับมาแล้วจำไม่ได้ว่าค้างอยู่ตรงไหน

## สถานะ v1

**โค้ดครบแล้ว** — ticket ทั้ง 14 ใบ commit แล้ว บวก migration safety net, migration refactor,
ticket docs audit และ index ของ Events

Definition of Done ใน `spec-v1.md` มี 5 ข้อ:

| ข้อ | สถานะ |
|---|---|
| `flutter analyze` สะอาด + coverage ≥ 80% ใน CI | ✅ พิสูจน์แล้ว (438+ เทสต์, 97.5%) |
| ติดตั้งบน Android เครื่องจริง ใช้ได้ทั้งวันแบบออฟไลน์ ข้อมูลอยู่ครบ | ❌ ยังไม่พิสูจน์ |
| สาม Lens อ่านข้อมูลชุดเดียวกันและอัปเดตตามกัน | ⚠️ มีเทสต์ แต่ยังไม่ยืนยันบนเครื่องจริง |
| ไม่มี overflow ที่ตัวอักษร 1.0 และ 1.3 เท่า | ⚠️ มี `test/accessibility_polish_test.dart` แต่ยังไม่ยืนยันบนเครื่องจริง |
| ธีมสว่าง/มืดถูกทั้งสองโหมด และจำค่าข้ามการเปิดแอป | ⚠️ มีเทสต์ แต่ยังไม่ยืนยันบนเครื่องจริง |

## ขั้นต่อไป — มีอย่างเดียว

```
flutter build apk --release
```

แล้วลงเครื่องจริง ใช้จดงานจริงสักวัน

ตัว release ที่ค้างใน `build/` เป็นของ **24 ส.ค.** คือก่อน ticket 10-14 ทั้งหมด
ยังไม่เคยเห็น Lens Sub, หน้าตั้งค่า, งาน a11y หรือ migration v5

เหตุผลที่ข้อนี้คุ้ม: fix สองตัวก่อนหน้า (`90d7a36` นัดหมายไม่โผล่ในมุมมองวัน,
`701d744` ชิปใน picker เพี้ยน) มาจากการใช้จริงทั้งคู่ เทสต์ทั้งชุดจับไม่ได้

**เจอบั๊ก → แก้ · ไม่เจอ → v1 จบ**

## ทำตอนจะปล่อยให้คนอื่นใช้ (ยังไม่ต้องตอนนี้)

- **release ยังเซ็นด้วย debug key** — `android/app/build.gradle.kts:30` ยังเป็น TODO
  อัปขึ้น Play Store ไม่ได้ และถ้าเปลี่ยนไปใช้ key จริงทีหลัง เครื่องที่ลงตัวเก่าไว้
  ต้องถอนแล้วลงใหม่ = ข้อมูลหาย ทำก่อนแจกครั้งแรก
- **CI ไม่บิลด์ APK** — `.github/workflows/ci.yml` รันแค่ analyze/test/coverage
  แปลว่าโค้ดที่คอมไพล์เป็นแอปไม่ได้ยังผ่าน CI ได้ เพิ่ม `flutter build apk --debug` ปิดช่องนี้
- **`kotlin.incremental=false`** — `android/gradle.properties:12` ใส่ไว้แก้ `compileDebugKotlin`
  ล้มทุกครั้ง ลองเอาออกเป็นระยะดูว่า Kotlin แก้ให้หรือยัง (แค่ความเร็วบิลด์)

## กติกาที่ต้องจำถ้าแก้ฐานข้อมูล

ตั้งแต่ `7d6d6d8` เป็นต้นมา ทุกครั้งที่ bump `schemaVersion` **ต้องมาพร้อม**:

1. snapshot ใหม่ใน `drift_schemas/` (ดูวิธีใน `drift_schemas/README.md`)
2. regenerate `test/core/database/generated_migrations/`
3. migration test ที่พิสูจน์ว่าข้อมูลเดิมรอด
4. พิสูจน์ว่าเทสต์กัดจริง — ถอด migration step ออกแล้วต้องแดง

`onUpgrade` เป็น explicit mapping (`if (from < N)`) ไม่ใช่ loop `allTables` แล้ว
จึงรองรับ `addColumn` / `createIndex` ได้ ไม่ใช่แค่เพิ่มตารางใหม่

## Auth / Account phase

Auth/Account มี spec และ tickets แล้วที่ `docs/spec-auth.md` และ `docs/auth-tickets/` โดย Ticket 01-05 ทำ ownership, Google sign-in, Guest claim, offline session และ multi-user isolation แล้ว Ticket 06 ปิดงาน accessibility + release verification

ขอบเขต Auth รอบนี้ยัง **ไม่รวม** remote application-data Sync/RLS rollout, Delete Account, Google Auth สำหรับ iOS/Web/macOS/Windows และ Terms/Privacy destinations จริง ดู Android verification runbook ที่ `docs/auth-tickets/06-auth-accessibility-release-verification-android-smoke.md`

## Phase 2 foundation — Sync/RLS → Export/Import → Delete Account

มี spec และ ticket แล้ว (2026-09-28) ที่ [`docs/syncrls-tickets/`](syncrls-tickets/spec.md) ยังไม่เริ่มโค้ด
ticket ที่เริ่มได้ทันที: **01** (soft delete + migration v7) และ **02** (Supabase schema + RLS + pgTAP) ทำคู่ขนานกันได้
เหตุผลเรื่องกลไก sync อยู่ที่ `docs/adr/0005-sync-soft-delete-lww-server-cursor.md`

## phase 2 เดิม — งานอื่นที่ยังไม่มี spec รวม

ไม่มี `spec-v2.md` มีแต่ "รายการที่เลื่อนไป" กระจายอยู่:

- `docs/spec-v1.md` หัวข้อ **Out of Scope** — sync, auth, แจ้งเตือน, iOS, หลายสกุลเงิน,
  ลาก Gantt, export/backup, voice input, หลายภาษา
- `docs/adr/0001` sync กลับมาพร้อมกันใน phase 2 · `0002` auth · `0003` แจ้งเตือน
- `supabase/migrations/` — schema ฝั่ง Postgres ที่ version และ deploy ด้วย Supabase CLI; Drift v7 เป็น canonical model

ถ้าจะทำต่อ ของที่ขาดคือ `docs/spec-v2.md` รูปแบบเดียวกับ v1 (Problem Statement,
User Stories, Implementation Decisions, Definition of Done) แล้วแตกเป็น ticket ที่มี
`Blocked by` เพราะกระบวนการนี้ใช้ได้ผลมาแล้ว 14 ใบ

**แต่อย่าเพิ่งเขียนก่อนได้ใช้ v1 จริง** — ถ้าใช้แล้วเจอว่าบางอย่างในดีไซน์ไม่เวิร์ค
มันจะเปลี่ยนสิ่งที่ควรอยู่ใน v2 ด้วย เขียนแผนก่อนใช้ของจริงคือเดา

## ค้างอยู่เรื่องเดียว

`docs/tickets/` ทุกใบ audit แล้ว ยกเว้นถ้าเจอบั๊กจากการใช้จริงแล้วแก้ ควรอัปเดตใบที่เกี่ยวด้วย
