# ต้องทำอะไรต่อ

อัปเดตล่าสุด: 2026-12-07 · HEAD ตอนเขียน: `34e44f1` บน `notifications` · notification ticket 03 (หน้าตั้งค่าเต็มจอ) done และ commit แล้ว 2026-12-07 ยังไม่ได้ push · เขียน spec และ ticket ชุดแจ้งเตือนแล้ว 2026-12-06 · Pop Bento ticket 01–13 merge เข้า `main` แล้ว (fast-forward จาก branch `pop-bento` ซึ่งต่อจาก `e011ee9`) และ push แล้ว 2026-12-06

อ่านไฟล์นี้ก่อนถ้ากลับมาแล้วจำไม่ได้ว่าค้างอยู่ตรงไหน

## สรุปสั้น

ชุดที่เปิดอยู่คือ **แจ้งเตือน ปลุกแบบนาฬิกา และหน้าตั้งค่าใหม่** ที่ `docs/notification-tickets/` (9 ใบ, ADR-0010 แทน ADR-0003) ดีไซน์อนุมัติแล้ว 2026-12-06 อยู่บน canvas เดิมสองแถวล่างสุด ทำบน branch `notifications` ticket 01 (tracer แจ้งเตือนนัด) done 2026-12-06 ยังไม่ได้ push · ticket 02 (ช่องเตือนรายนัด/รายบริการ + วันตัดเงินล่าสุด, Drift v9, Supabase migration `20261206000200_reminders_and_last_billed.sql`, export รุ่น 3) done 2026-12-06 migration ขึ้นโปรเจกต์จริงแล้ว (`supabase db push --remote` 2026-12-06) smoke ผ่านครบรวมซิงก์สองเครื่อง commit แล้ว (`34e44f1`) ยังไม่ได้ push · ticket 03 (ตั้งค่าเป็นหน้าเต็มที่ `/settings` แบบ Pop Bento การ์ดบัญชีพร้อมแถวซิงก์ ปุ่มออกจากระบบท้ายหน้า ลบ `settings_sheet.dart`) done 2026-12-07 smoke ผ่าน 12 ข้อ commit แล้ว ยังไม่ได้ push · ไม่มีสิทธิ์เตือนตรงเวลาแล้ว Android 16 เตือนช้าได้ถึง 1 ชม. เจ้าของงานเลือกให้แผงขออนุญาตของ 04 แก้ ลำดับอยู่ท้าย `spec.md` ของชุด เจ้าของงานอนุมัติ dependency สามตัว (`flutter_local_notifications`, `timezone`, `flutter_timezone`) แล้ว 2026-12-06 และให้รวมคอลัมน์วันตัดเงินล่าสุดของ Subscription ไว้ใน ticket 02 · Widget หน้าโฮมดีไซน์อนุมัติแล้วแต่เป็นชุดถัดไป

ชุดอื่นปิดครบและอยู่ใน `docs/done-tickets/` ชุดที่ปิดล่าสุดคือ **Pop Bento — ดีไซน์ใหม่ทั้งแอป** ที่ `docs/done-tickets/pop-bento-tickets/` (ย้ายมาจาก `docs/pop-bento-tickets/` 2026-12-06) merge เข้า `main` แล้ว 2026-12-06 (13 ใบ — 01 theme, 02 Today/shell, 03 Space และ 04 ฟอร์มงาน/โปรเจกต์ + ตัวเลือกวันที่ เสร็จแล้ว 2026-12-05 · 05 ฟอร์มนัด + ตัวเลือกเวลา + คำเตือนนัดชนในฟอร์ม 06 แถบสัปดาห์ + ตารางนัดรายชั่วโมง + แถบเตือนนัดชน 07 ไทม์ไลน์ และ 08 ปฏิทินรายเดือนของ Time เสร็จแล้ว 2026-12-06 · 09 Sub ตัดเงินถัดไป, 10 ข้อมูลไอคอนบริการ (Drift v8, Supabase, sync, export รุ่น 2, catalog) และ 11 ไอคอนบริการบนจอ + ตัวเลือกไอคอน + ฟอร์ม Subscription เสร็จแล้ว 2026-12-06 · 12 ฉลองเคลียร์งานวันนี้ครบ + ตรวจการเคลื่อนไหวทั้งแอป เสร็จแล้ว 2026-12-06 ครบทั้งชุด · 13 เพิ่มหลังปิดชุดจากข้อสังเกตของเจ้าของงาน 2026-12-06: ทุก Lens ไล่ขึ้นและนับตัวเลขทุกครั้งที่เข้า, เข้า Time เปิดนัดหมายของวันนี้, หัววันที่สองบรรทัด, แถบสัปดาห์เลื่อนตามนิ้ว, กล่อง bento แบบ B — done 2026-12-06 เจ้าของงานดูบนเครื่องสี่รอบแล้วสั่ง commit)
ดีไซน์อนุมัติแล้ว (ADR-0009) ภาพอยู่บน canvas https://claude.ai/artifact/SEEhNFbNPNK7S4WFMfPpuh ลำดับ ticket อยู่ท้าย `spec.md` ของชุด

ชุดก่อนหน้าคือ `docs/done-tickets/dod-followup-tickets/` (2 ใบ) ที่แก้ข้อสังเกต 3 ข้อจาก DoD ของ v1 ผ่าน Android smoke 2026-12-05
merge branch `dod-followups` เข้า `main` แล้ว (fast-forward) และ push แล้ว 2026-12-05 ข้อสังเกตใหม่จาก smoke 1 ข้อ เจ้าของงานเลือกปล่อยไว้ (ดูหัวข้อเลื่อนออกไปโดยตั้งใจ)

ชุดก่อนหน้าคือ **Today (หน้าแรก) + ปรับหน้าตาทั้งแอป** ที่ `docs/done-tickets/today-tickets/` (ADR-0008) ปิดครบทั้ง 4 ใบ ทำบน `main` โดยตรง (`today-home` ถูก merge แล้ว)
02–04 ผ่าน Android smoke (02 วันที่ 2026-12-04, 03 และ 04 วันที่ 2026-12-05)
สีและฟอนต์ของแอปเป็น Pop Bento แล้วตั้งแต่ pop-bento ticket 01 (token ทั้งหมดอยู่ใน `core/theme` ตามหัวข้อ Theme ของ `docs/done-tickets/pop-bento-tickets/spec.md`) Today และ shell (หัวจอ แถบล่าง ปุ่ม +) เป็นโครงใหม่ตั้งแต่ ticket 02, Space (การ์ดต่อโปรเจกต์) ตั้งแต่ ticket 03 และฟอร์มงาน/โปรเจกต์กับตัวเลือกวันที่ของแอป (แทน `showDatePicker` ทั้งแอป) ตั้งแต่ ticket 04 ฟอร์มนัดกับตัวเลือกเวลาของแอป (แทน `showTimePicker`) พร้อมคำเตือนนัดชนในฟอร์มตั้งแต่ ticket 05 มุมมองวันนี้/นัดหมายของ Time (แถบสัปดาห์ ตารางรายชั่วโมง แถบเตือนนัดชน) ตั้งแต่ ticket 06 ไทม์ไลน์ (แถบจาง/ทึบ/เส้นประ ป้ายเลยกำหนด ชิปวันที่ที่ขอบ คำอธิบายสัญลักษณ์) ตั้งแต่ ticket 07 และมุมมองย่อยที่สี่ "ปฏิทิน" (ตารางเดือนพร้อมเครื่องหมายงาน/นัด/ตัดเงิน/นัดชน และรายการของวันที่เลือก) ตั้งแต่ ticket 08 หน้า Sub (การ์ดสรุปพื้นทึบ หมวด "ตัดเงินถัดไป" ทุกบริการบนเส้นเวลา ปุ่มสลับต่ออายุย้ายเข้าฟอร์ม) ตั้งแต่ ticket 09 ข้อมูลไอคอนบริการ (`Subscription.icon` และ catalog ใน `features/sub/domain/service_icon.dart`) มีตั้งแต่ ticket 10 และขึ้นจอตั้งแต่ ticket 11: `ServiceIconTile` ในการ์ด Sub การ์ดเล็กของ Today และรายการของปฏิทิน ตัวเลือกไอคอน (`service_icon_picker.dart`) และฟอร์ม Subscription บนโครงฟอร์มร่วมที่ใส่ไอคอนกับหมวดให้เองจากชื่อ (`ServiceIconFill`)

| ชุดงาน | ticket | สถานะ |
|---|---|---|
| v1 — สาม Lens, ตั้งค่า, a11y | `docs/done-tickets/tickets/` 14 ใบ | โค้ดครบ · DoD ผ่านบน AVD แล้ว เหลือใช้จริงบนโทรศัพท์ (ดูด้านล่าง) |
| Auth/Account | `docs/done-tickets/auth-tickets/` 01–06 | done ทุกใบ |
| Phase 2 foundation — Sync/RLS → Export/Import → Delete Account | `docs/done-tickets/syncrls-tickets/` 01–09 | done ทุกใบ ผ่าน Android smoke แล้ว ใบสุดท้าย (09 ลบบัญชี) ผ่าน 2026-12-04 |
| Today (หน้าแรก) + ปรับหน้าตา | `docs/done-tickets/today-tickets/` 01–04 | done ทุกใบ (02–04 ผ่าน Android smoke) · หน้าตาชั่วคราว ถูกแทนที่ด้วย Pop Bento |
| ข้อสังเกตจาก DoD ของ v1 | `docs/done-tickets/dod-followup-tickets/` 01–02 | done ทุกใบ ผ่าน Android smoke 2026-12-05 · merge เข้า `main` แล้ว |
| Pop Bento — ดีไซน์ใหม่ทั้งแอป | `docs/done-tickets/pop-bento-tickets/` 01–13 | done ทุกใบ · merge เข้า `main` แล้ว 2026-12-06 (`0c16bc9`) · 13 done 2026-12-06 (การเคลื่อนไหวทุกครั้งที่เข้า Lens + กล่อง bento แบบ B, ผ่าน Android smoke) · 01–04 done (ผ่าน Android smoke 2026-12-05) · 05–09 done (ผ่าน Android smoke 2026-12-06) · 10 done 2026-12-06 (ข้อมูลล้วน ไม่มี UI จึงไม่มี smoke) · 11 done 2026-12-06 (ผ่าน Android smoke รวมซิงก์ข้ามสองเครื่อง) · 12 done 2026-12-06 (ผ่าน Android smoke) · ADR-0009 |
| แจ้งเตือน ปลุกแบบนาฬิกา และหน้าตั้งค่าใหม่ | `docs/notification-tickets/` 01–09 | 01 done 2026-12-06 บน branch `notifications` (smoke PASS · ยังไม่ push) · 02 done 2026-12-06 (smoke PASS รวมซิงก์สองเครื่อง · migration ขึ้นโปรเจกต์จริงแล้ว) · 03 done 2026-12-07 (smoke PASS 12 ข้อ · commit แล้ว ยังไม่ push) · 04–09 ready (ADR-0010) |

งานที่เข้ามาหลังปิด ticket 08 (ต.ค.–ธ.ค.): redesign Space และ polish Time/Sub/ตั้งค่า/บัญชี
(`2935485`, `f605933`), ลบบัญชี (`9f172f9`), แก้ปัญหาเปิดแอปตอนออฟไลน์แล้วซิงก์ล้ม (`92089c2`),
ให้ TalkBack อ่านหัวข้อเป็นหัวข้อ (`3d0b22c`), ร่าง PRD (`48bf3de`)
และบน branch `today-home`: วางแผน Today (`840d65a`), กติกา Today ในชั้น domain (`50e62d9`),
Lens Today + แถบล่างสี่ช่อง พร้อมแก้เกณฑ์ความกว้างทั้งแอปให้ใช้ได้กับตัวอักษรขยายแบบไม่เป็นเส้นตรงของ Android 14+

## CI — เขียวแล้วตั้งแต่ 2026-12-05

workflow `ci` ทั้งสอง job ผ่าน (run `47494344040` ที่ `ca9210d`) เป็นครั้งแรกตั้งแต่ 2026-09-29

`database-tests` เคยล้มทุกรอบตั้งแต่ `d8ccae6` เพราะ contract test ของ sync สร้าง `SupabaseClient` เองโดยไม่มีที่เก็บของ PKCE
จึงล้มที่ `signUp` ก่อนถึงโค้ด sync แก้โดยให้ client ในเทสต์ใช้ implicit flow ไม่ได้แตะโค้ดของแอป
รายละเอียดและวิธีรันในเครื่องอยู่ที่ [`docs/troubleshooting/contract-test-pkce-async-storage.md`](troubleshooting/contract-test-pkce-async-storage.md)
ข้อควรรู้: ในเครื่องต้อง `npx --yes supabase db reset` ก่อนรันทุกครั้ง เพราะเทสต์ใช้ id ตายตัว

ตรวจซ้ำ:

```
gh run list --limit 5
gh run view <run-id> --log-failed
```

## Definition of Done ของ v1 — ผ่านบน AVD แล้ว

จำลองการใช้งานหนึ่งวันบน Pixel_10_Pro AVD เมื่อ 2026-12-05 ผลและวิธีตรวจอยู่ที่ [`docs/done-tickets/tickets/v1-dod-android-smoke.md`](done-tickets/tickets/v1-dod-android-smoke.md)

| ข้อ | สถานะ |
|---|---|
| `flutter analyze` สะอาด + coverage ≥ 80% ใน CI | ✅ workflow `ci` เขียวทั้งสอง job (1049 เทสต์, 95.7%, run `47494344040`) |
| ติดตั้งบน Android ใช้ได้ทั้งวันแบบออฟไลน์ ข้อมูลอยู่ครบ | ✅ บน AVD ออฟไลน์ทั้งวัน ข้อมูลครบหลัง force-stop, หลัง Android ฆ่าแอปตอนอยู่เบื้องหลัง และหลังเครื่องปิดสนิทแล้วบูตใหม่ · ยังไม่ได้ลองบนโทรศัพท์จริงและโหมด User |
| สาม Lens อ่านข้อมูลชุดเดียวกันและอัปเดตตามกัน | ✅ เพิ่ม/แก้/ติ๊ก/ลบจาก Lens หนึ่งแล้วอีก Lens เห็นทันที |
| ไม่มี overflow ที่ตัวอักษร 1.0 และ 1.3 เท่า | ✅ ทุกจอรวมส่วนที่ต้องเลื่อน ฟอร์ม และแผงตั้งค่า |
| ธีมสว่าง/มืดถูกทั้งสองโหมด และจำค่าข้ามการเปิดแอป | ✅ "มืด", "สว่าง" และ "ตามระบบ" ยังอยู่หลังเปิดแอปใหม่ |

ส่วนที่เหลือเป็นของเจ้าของงาน: ใช้จดงานจริงบนโทรศัพท์ของตัวเองแล้วดูว่าติดตรงไหน
ข้อสังเกต 3 ข้อจากรอบนี้แก้แล้วเมื่อ 2026-12-05 (ดู `docs/done-tickets/dod-followup-tickets/`)

## ขั้นต่อไป — ตามลำดับ

1. ~~ทำ CI ให้เขียว~~ — เสร็จแล้ว 2026-12-05 ดูหัวข้อ CI ด้านบน
2. ~~Merge branch `dod-followups` เข้า `main`~~ — เสร็จแล้ว 2026-12-05 (fast-forward และ push แล้ว)
3. ~~ทำชุด Pop Bento~~ — เสร็จครบ 13 ใบ (01–04 วันที่ 2026-12-05, 05–13 วันที่ 2026-12-06) merge `pop-bento` เข้า `main` แบบ fast-forward และ push แล้ว 2026-12-06 (`0c16bc9`) CI รันจาก push เข้า `main` ครั้งนี้เป็นครั้งแรกของโค้ดชุดนี้ ยังไม่ได้ดูผล รายการการเคลื่อนไหวทั้งหมดของแอปอยู่ท้าย `12-celebration-and-motion-audit.md` และส่วนที่เปลี่ยนใน ticket 13 อยู่ท้าย `13-motion-on-every-entry-and-bento-fill.md`
   ย้ายโฟลเดอร์ ticket ไปไว้ที่ `docs/done-tickets/pop-bento-tickets/` แล้ว 2026-12-06 พร้อมแก้ลิงก์ทุกที่ที่ชี้มา (`AGENTS.md`, ADR-0009, `spec-v1.md`, `PRD.md`, troubleshooting และคอมเมนต์ในโค้ด) ที่ยังค้าง: ดูผล CI ของ push เข้า `main`
   ข้อมูลในแอปบน AVD ตอนนี้เป็นของเจ้าของงานที่สร้างใหม่หลังข้อมูลหายระหว่าง smoke ของ 12 (`flutter run --profile` ถอนแอปเดิมเพราะ version code ต่ำกว่า ดู `docs/troubleshooting/avd-smoke-device-quirks.md` ข้อ 4) smoke ของ 13 ใช้ข้อมูลนี้โดยไม่แก้หรือลบ ลงทับด้วย APK release แบบ `--split-per-abi` เท่านั้น
   migration `20261206000100_subscription_icon.sql` ของ ticket 10 ขึ้นโปรเจกต์ Supabase จริงแล้ว 2026-12-06 (`supabase db push --remote` — CLI รุ่นใหม่ต้องใส่ `--remote` ดู `docs/supabase-deployment.md`) แอปที่มีไอคอนบริการลงบนเครื่องที่ login อยู่ได้แล้ว · workflow `ci` ทำงานเฉพาะ push เข้า `main` และ pull request branch `pop-bento` ยังไม่มี PR ผล CI ของ ticket 10–11 จะเห็นตอนเปิด PR หรือ merge
   ใช้จริงบนโทรศัพท์ (ข้อ 4) ทำไปพร้อมกันได้ ถ้าเจอว่าอะไรในดีไซน์ไม่เวิร์คให้แก้ spec ของชุดก่อนทำ ticket ที่เกี่ยว
   ข้อสังเกต 2 ข้อจาก smoke ของ 04 ที่เจ้าของงานสั่งให้ทำก่อน 05 ปิดแล้ว 2026-12-06:
   - ~~แถบเฉดสีถูก TalkBack อ่านซ้ำ~~ — สาเหตุอยู่ใน Flutter engine ซึ่งส่งอีเวนต์ SELECTED ตามหลัง FOCUSED ให้ทุก node ที่ปรับค่าได้ Slider เปล่าก็อ่านซ้ำ เจ้าของงานเลือกคง Slider ไว้ (ปัดขึ้น/ลงปรับค่าได้) ดู [เคส](troubleshooting/talkback-slider-announced-twice.md) ตรวจซ้ำเมื่ออัปเกรด Flutter
   - ~~ปุ่มยืนยันของตัวเลือกวันที่ไม่มีปี พ.ศ.~~ — ใส่ปีให้วันที่ที่ไม่ใช่ปีนี้แล้ว ("ใช้ 4 ม.ค. 2570") ด้วย `thaiRangeOfYear` ปุ่มวัดกับคำยาวสุดแบบมีปีเมื่อมีปี จึงไม่สลับคู่/ซ้อนระหว่างแตะวันในปีเดียวกัน ตรวจบน AVD แล้ว
4. **ใช้จริงบนโทรศัพท์ของตัวเอง** — ส่วนที่ทดสอบได้ผ่านบน AVD แล้ว
   (`docs/done-tickets/tickets/v1-dod-android-smoke.md`) ไม่เจอบั๊ก เหลือการใช้จดงานจริงตอนเป็น Guest และ User
   ซึ่ง AVD ทำแทนไม่ได้ ข้อสังเกต 3 ข้อท้ายเอกสารนั้นแก้แล้ว
   เหตุผลที่คุ้ม: บั๊กหลายตัวที่ผ่านมา (`90d7a36` นัดหมายไม่โผล่ในมุมมองวัน, `701d744` ชิปใน picker เพี้ยน,
   `92089c2` เปิดแอปออฟไลน์แล้วซิงก์ล้ม) เจอจากการใช้จริงหรือจาก smoke ทั้งหมด เทสต์ทั้งชุดจับไม่ได้
   **เจอบั๊ก → แก้และอัปเดต ticket ที่เกี่ยวกับบั๊กนั้น · ไม่เจอ → v1 จบ**
5. **ตัดสินใจ 4 ข้อใน `docs/PRD.md` ข้อ 11** — เป้าหมายรอบหน้า (คุณภาพ MVP บน Android หรือซิงก์ข้ามเครื่อง),
   แจ้งเตือนทำเลยหรือรอ, ชื่อบนสโตร์, onboarding หรือแค่ empty state — ข้อแจ้งเตือนตอบแล้ว 2026-12-06: ทำเลย
6. **เขียน spec และ ticket ของเฟสถัดไป** (Today เสร็จแล้วที่ `docs/done-tickets/today-tickets/`, Pop Bento เสร็จแล้วที่ `docs/done-tickets/pop-bento-tickets/`) ใช้รูปแบบเดียวกับ `docs/spec-v1.md` / `docs/done-tickets/syncrls-tickets/spec.md`
   (Problem Statement, User Stories, Implementation Decisions, Testing Decisions, Out of Scope)
   แล้วแตกเป็น ticket ที่มี `Blocked by` กระบวนการนี้ใช้ได้ผลมาแล้ว 29 ใบ
   ทำข้อ 4 ก่อน — ถ้าใช้จริงแล้วเจอว่าดีไซน์บางอย่างไม่เวิร์ค สิ่งที่ควรอยู่ในเฟสถัดไปก็จะเปลี่ยนตาม
7. **ทำชุดแจ้งเตือน** — `docs/notification-tickets/` 9 ใบ (spec และ ADR-0010 เขียนแล้ว 2026-12-06)
   dependency สามตัวอนุมัติแล้ว 2026-12-06 · 02 (schema v9 รวมวันตัดเงินล่าสุด) กับ 03 (หน้าตั้งค่า) ทำขนานกับ 01 ได้
   ถัดไปคือ Widget หน้าโฮม: ดีไซน์อนุมัติแล้ว (artboard "Widget หน้าโฮม") ต้องเขียน spec แยกและขออนุมัติ `home_widget`

## ทำก่อนปล่อยให้คนอื่นใช้ / ขึ้น Play Store

- **release ยังเซ็นด้วย debug key** — `android/app/build.gradle.kts:32` ยังมี TODO ค้างอยู่
  อัปขึ้น Play Store ไม่ได้ ถ้าเปลี่ยนไปใช้ key จริงทีหลัง เครื่องที่ลงตัวเก่าไว้ต้องถอนแล้วลงใหม่ ข้อมูลในเครื่องจะหาย
  และต้องอัปเดต SHA-1 ใน Google Android OAuth client ให้ตรงกับ key ใหม่ ไม่งั้น Google sign-in จะใช้ไม่ได้
  (ดู `docs/done-tickets/auth-tickets/06-auth-accessibility-release-verification-android-smoke.md`)
- **Terms/Privacy ยังไม่มีปลายทางจริง** และยังไม่มี **web URL สำหรับขอลบบัญชี** ซึ่ง Play policy บังคับ
  (Out of Scope ของ `docs/spec-auth.md` และ `docs/done-tickets/syncrls-tickets/spec.md`)
- **CI ไม่บิลด์ APK** — `.github/workflows/ci.yml` มีแค่ analyze/test/coverage และ database tests
  โค้ดที่คอมไพล์เป็นแอปไม่ได้จึงยังผ่าน CI ได้ ควรเพิ่ม `flutter build apk --debug`
- **`kotlin.incremental=false`** — `android/gradle.properties:12` ใส่ไว้แก้ `compileDebugKotlin`
  ที่ล้มทุกครั้ง ลองเอาออกเป็นระยะว่า Kotlin แก้ปัญหาแล้วหรือยัง (กระทบแค่ความเร็วบิลด์)
- **สิทธิ์แจ้งเตือนกับนโยบาย Play** (หลังชุดแจ้งเตือน) — Google ให้ `USE_FULL_SCREEN_INTENT` อัตโนมัติเฉพาะแอปนาฬิกาปลุก
  และแอปโทร และคุม `SCHEDULE_EXACT_ALARM` ต้องตรวจนโยบายรุ่นล่าสุดและกรอก declaration ใน Play Console ก่อนอัปโหลด
  (ADR-0010, `docs/notification-tickets/spec.md` Further Notes)

## เลื่อนออกไปโดยตั้งใจ

ยังไม่มี spec รวมของเฟสถัดไป มีแต่รายการที่ถูกเลื่อนกระจายอยู่ตามเอกสารต่าง ๆ:

- `docs/spec-v1.md` หัวข้อ **Out of Scope** ที่ยังไม่ได้ทำ — แจ้งเตือน, iOS, หลายสกุลเงิน, ลาก Gantt, voice input, หลายภาษา
- `docs/done-tickets/syncrls-tickets/spec.md` หัวข้อ **Out of Scope** — Supabase Realtime, sync สำหรับ Guest,
  ล้าง tombstone, keep-alive กัน Supabase free tier pause, export แบบ CSV และ backup อัตโนมัติ, iOS/Web/desktop
- `docs/spec-auth.md` — Google Auth บน iOS/Web/macOS/Windows
- Widget บนหน้าโฮม — ดีไซน์อนุมัติแล้ว 2026-12-06 เป็นชุดถัดไปหลังแจ้งเตือน (ADR-0010) · แจ้งเตือนเองไม่ได้เลื่อนแล้ว (`docs/notification-tickets/`)
- `docs/PRD.md` ข้อ 8 — ข้อเสนอลำดับเฟส (Phase 0–3) สำหรับรายการเหล่านี้
- **คอลัมน์ "วันที่ตัดเงินล่าสุด" ของ Subscription** — ทำแล้วใน `docs/notification-tickets/` ticket 02 2026-12-06 (schema v9 ครั้งเดียวกับช่องเตือน) · เดิม: ปิดต่ออายุหลังรอบที่ตัดไปแล้วในเดือนนั้น ยอด "ตัดเงินจริงในเดือน…"
  จะไม่นับรอบนั้น เพราะวันที่ช่องเดียวถูกทับด้วยรอบถัดไป เลือกปล่อยไว้เมื่อ 2026-12-05 ให้ทำพร้อมงานที่ต้องแก้ตาราง
  subscriptions อยู่แล้ว (แจ้งเตือน, หลายสกุลเงิน) ถ้าใช้จริงแล้วเจอบ่อยให้ยกขึ้นมาก่อน รายละเอียดท้าย
  `docs/done-tickets/dod-followup-tickets/01-auto-renew-rolls-billing-date-android-smoke.md`

## กติกาที่ต้องจำถ้าแก้ฐานข้อมูล

**Drift (ในเครื่อง)** — ตอนนี้ `schemaVersion` = 9 ตั้งแต่ notification ticket 02 (v9 เพิ่มช่องเตือนของ events/subscriptions กับ `subscriptions.last_billed_date`, v8 เพิ่ม `subscriptions.icon` ใน pop-bento ticket 10, v7 มาจาก `7d6d6d8`) ทุกครั้งที่ bump `schemaVersion` **ต้องมาพร้อม**:

1. snapshot ใหม่ใน `drift_schemas/` (ดูวิธีใน `drift_schemas/README.md`)
2. regenerate `test/core/database/generated_migrations/`
3. migration test ที่พิสูจน์ว่าข้อมูลเดิมรอด
4. พิสูจน์ว่าเทสต์จับได้จริง — ถอด migration step ออกแล้วเทสต์ต้องแดง

`onUpgrade` เป็น explicit mapping (`if (from < N)`) ไม่ใช่ loop `allTables` แล้ว
จึงรองรับ `addColumn` / `createIndex` ได้ ไม่ใช่แค่เพิ่มตารางใหม่

**Supabase (cloud)** — schema อยู่ใน `supabase/migrations/` เทสต์ pgTAP อยู่ใน `supabase/tests/database/`
Drift (v9) ยังเป็น canonical model วิธีตรวจในเครื่อง deploy และลำดับ deploy (migration ก่อนแอป) อยู่ที่ `docs/supabase-deployment.md`
เหตุผลของกลไก sync (soft delete, LWW, server cursor) อยู่ที่ `docs/adr/0005-sync-soft-delete-lww-server-cursor.md`
