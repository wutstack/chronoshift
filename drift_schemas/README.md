# Drift schema history

ไฟล์ `drift_schema_vN.json` ในโฟลเดอร์นี้เป็น historical schema snapshots สำหรับ migration tests ของ `AppDatabase`

| Schema | Commit | ตารางที่เพิ่มในเวอร์ชันนั้น |
| --- | --- | --- |
| v1 | `43ba3cb` | `projects` |
| v2 | `0996df0` | `tasks` |
| v3 | `b21ae09` | `events` |
| v4 | `ba84e31` | `subscriptions` |
| v5 | `73a4900` | index `events_date_start_created_idx` บน `(event_date, start_time, created_at)` |
| v6 | auth ticket 01 | nullable `user_id` บนข้อมูลหลักทั้ง 4 ตาราง + owner-scoped indexes |
| v7 | sync/RLS ticket 01 | `deleted_at` + `sync_pending` บนข้อมูลหลักทั้ง 4 ตาราง + `sync_pull_cursors` |
| v8 | pop-bento ticket 10 | nullable `icon` บน `subscriptions` (Service icon) |
| v9 | notification ticket 02 | `reminder_minutes` (null ได้ ค่าตั้งต้น 15) + `alarm` บน `events` · `reminder_days` (null ได้ ค่าตั้งต้น 1) + nullable `last_billed_date` บน `subscriptions` |

## การ regenerate snapshot

ต้อง checkout source ของ commit ตามตาราง (แนะนำใช้ temporary git worktree) ก่อน จากนั้น copy `build.yaml` จาก HEAD ปัจจุบันเข้า temporary worktree ด้วย เพราะ commit v1–v4 ยังไม่มีไฟล์นี้ แล้วค่อยรัน `flutter pub get` และ `dart run build_runner build` เพราะ generated Drift files ไม่ได้อยู่ใน git

historical lockfile ของ v1–v4 resolve เป็น `drift 2.34.3` + `drift_dev 2.34.0` ซึ่ง `drift_dev schema` compile ไม่ผ่านด้วยกัน ให้ pin/override `drift` เป็น `2.34.0` **เฉพาะ temporary worktree** ให้ตรงกับ `drift_dev 2.34.0` สำหรับการ dump เท่านั้น ห้ามแก้ historical commit เพื่อกลบประวัติ

จากนั้นรัน `drift_dev schema dump` จาก worktree ของเวอร์ชันนั้น โดยให้ output กลับมาที่โฟลเดอร์นี้ในชื่อ `drift_schema_vN.json`

`build.yaml` ตั้ง `store_date_time_values_as_text: true` ให้ตรงกับ `AppDatabase.options` และฐานข้อมูลจริงบนเครื่อง ห้าม dump schema โดยไม่มี option นี้ เพราะ `created_at` / `updated_at` จะถูก serialize เป็น `INTEGER` ทั้งที่ DB จริงใช้ `TEXT`

snapshot ของเวอร์ชันล่าสุดไม่ต้องใช้ worktree: dump จาก HEAD ได้เลยด้วย `dart run drift_dev schema dump lib/core/database/app_database.dart drift_schemas/`

หลังเปลี่ยน snapshot ให้ regenerate helper ที่ commit อยู่ใน `test/core/database/generated_migrations/` ด้วย `dart run drift_dev schema generate --data-classes --companions drift_schemas/ test/core/database/generated_migrations/` แล้วรัน `test/core/database/app_database_migration_test.dart` — ถ้าลืม `--data-classes --companions` helper ของทุกเวอร์ชันเดิมจะถูกเขียนใหม่เป็นแบบไม่มี data class (diff หลายพันบรรทัด) ทั้งที่ schema ไม่ได้เปลี่ยน
