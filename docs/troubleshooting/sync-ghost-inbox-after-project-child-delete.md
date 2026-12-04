# Sync ghost Inbox row หลังลบ Project + child บนอีกเครื่อง

**วันที่:** 2026-09-30
**สถานะ:** แก้ใน working tree, automated verification ผ่าน และ Android rerun ของ Ticket 06 ผ่านแล้ว 2026-09-30

## อาการ

ระหว่าง Ticket 06 manual smoke หลัง Scenario 2 ผ่านแล้ว ผู้ใช้ลบข้อมูลชุดทดสอบทั้งหมดบน Device A แล้ว sync ขึ้น Supabase จากนั้น Device B sync ลงมา:

- Project ที่ถูกลบหายจาก B ถูกต้อง
- Task เดิม `T06-DE-RESURRECTED` ไม่หาย แต่กลายเป็น Inbox/ไม่มี Project
- กด sync บน B แล้ว ghost Task นี้ไม่กลับไปปรากฏบน A
- สร้าง Task ใหม่ใน Inbox บน B แล้ว sync ไป A ได้ตามปกติ

อาการจึงไม่ใช่ transport/auto-sync พังทั้งระบบ แต่เป็น convergence bug เฉพาะกรณี Project tombstone กับ child tombstone เดินทางในรอบเดียวกัน

## วิธีทำซ้ำที่ยืนยัน

ใช้สอง local databases + fake remote เดียวกันแบบ deterministic:

1. A/B มี Project `p` และ Task/Event child เดียวกัน
2. A soft-delete child ก่อน
3. A soft-delete Project ทีหลัง
4. A sync ให้ Project + child tombstones ขึ้น remote
5. B sync โดย B ยังมี stale active child ที่อ้าง Project เดิม
6. implementation ก่อนแก้ทำให้ B เหลือ active child ใน Inbox แทนที่จะรับ child tombstone

Regression test:

`test/features/sync/all_tables_sync_test.dart`

ชื่อ:

`pulling Project and child tombstones does not leave ghost Inbox rows`

## หลักฐานว่า test จับ bug จริง

นำ `ProjectSyncService` เวอร์ชันก่อนแก้กลับมาชั่วคราวแล้วรันเฉพาะ regression test:

```text
Expected: DateTime:<2026-09-30 08:01:00.000Z>
Actual: <null>
```

`deletedAt == null` บน Device B คือ ghost active row แบบเดียวกับ manual smoke

หลัง restore fix regression test ผ่าน.

## สาเหตุที่ยืนยัน

`ProjectSyncService.syncNow()` เดิม sync ตามลำดับ:

`projects → tasks → events → subscriptions`

แต่หลัง sync `projects` เสร็จ ระบบเรียก `_moveChildrenOfDeletedProjectsToInbox()` ทันที **ก่อน pull Task/Event tombstones**.

เมื่อ B pull Project tombstone:

1. B ยังมี stale active child ที่อ้าง Project
2. reconciliation รีบย้าย child ไป Inbox
3. reconciliation bump `updated_at` และตั้ง `sync_pending = true`
4. จากนั้นจึง sync/pull child table
5. local synthetic Inbox version สามารถมี timestamp เท่ากับ/ใหม่กว่า tombstone ที่ควรลบ child
6. LWW จึงไม่ apply remote tombstone และ B เหลือ ghost Inbox row

ประเด็นสำคัญคือการเพิ่ม filter `deleted_at IS NULL` ใน reconciliation อย่างเดียว **ไม่พอ** เพราะตอนที่ B reconcile หลัง Project pull นั้น B ยังไม่รู้ว่า child ถูกลบบน remote จนกว่าจะ pull child table.

## วิธีแก้

แก้ `lib/features/sync/data/project_sync_service.dart` ดังนี้:

- เอา reconciliation ที่เกิดทันทีหลัง Project table ออก
- sync/pull child tables ให้เสร็จก่อน เพื่อให้ Task/Event tombstones apply ก่อน
- reconciliation ตอนท้ายย้ายเฉพาะ child ที่ `deleted_at IS NULL`
- ถ้ามี active child ที่ต้องย้าย Inbox จริง ให้ push ซ้ำเฉพาะ IDs ที่เพิ่ง reconcile ในรอบเดียวกัน
- ไม่ re-push pending/rejected rows อื่นทั้ง table เพื่อไม่ทำให้ rejected count ซ้ำหรือสร้าง side effect ใหม่

ผลคือ:

- child tombstone ชนะและถูกซ่อนตาม delete
- active child ของ Project ที่ถูกลบยังถูกย้าย Inbox ตาม requirement
- Inbox reconciliation ที่เกิดจริงยังขึ้น remote ใน sync รอบเดียวกัน

## แนวทางที่ไม่ใช้

### Filter deleted child อย่างเดียว

ไม่พอ เพราะ receiving device ยังเห็น stale child เป็น active ก่อน child table ถูก pull จึงยังสามารถสร้าง synthetic Inbox version ก่อนรู้ว่ามี tombstone.

### Sync child table ทั้งก้อนซ้ำหลัง reconciliation

ทำงานได้ใน happy path แต่ rejected pending row เดิมอาจถูก push/reject ซ้ำและทำให้ rejected count ผิด จึงเปลี่ยนเป็น push เฉพาะ reconciled child IDs.

## ไฟล์ที่เกี่ยวข้อง

- `lib/features/sync/data/project_sync_service.dart`
- `test/features/sync/all_tables_sync_test.dart`
- `docs/done-tickets/syncrls-tickets/06-sync-two-device-android-smoke-checklist.md`

## ผลตรวจ automated

Regression test บน fix:

```text
+1: All tests passed!
```

Sync suite:

```text
+30 ~2: All tests passed!
```

Analyze:

```text
No issues found!
```

Full test suite รอบสุดท้าย:

```text
+581 ~2: All tests passed!
```

มี full-suite run ก่อนหน้าหนึ่งรอบที่ `soft_delete_sync_pending_test.dart` fail แบบไม่ reproducible; รัน test นั้นเดี่ยวผ่านทันที และ full suite รอบถัดมาผ่านครบ จึงยังไม่มีหลักฐานว่าเป็น regression จาก fix นี้.

## Manual verification

Android rerun หลัง build จาก working tree ที่มี fix ผ่านแล้วเมื่อ 2026-09-30 โดยใช้ flow:

1. A/B baseline Project + Task เดียวกัน
2. ทำ delete/edit conflict ให้ Scenario 2 ผ่าน
3. หลังจากนั้น A ลบ Task และ Project ชุดนั้นทั้งหมด แล้ว sync
4. B sync
5. B ต้องไม่เหลือ ghost Task ใน Inbox
6. Task ใหม่ใน Inbox ยัง sync ข้ามเครื่องได้ตามปกติ
