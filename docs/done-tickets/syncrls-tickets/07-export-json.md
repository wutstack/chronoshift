# 07: Export JSON

**What to build:** ทั้ง Guest และ User กด "ส่งออกข้อมูล" ใน Settings แล้วได้ไฟล์ JSON ข้อมูลทั้งชุดของตัวตนที่ใช้อยู่ บันทึกไว้ที่ที่เลือกเองได้

**Blocked by:** 01: Soft delete + sync_pending + migration v7

**Status:** done

- [x] เพิ่ม dependency `file_picker` ตัวเดียว (อนุมัติแล้วใน spec)
- [x] ไฟล์มี `format`, `version`, `exportedAt` และ projects / tasks / events / subscriptions
- [x] แถวมี domain fields, `updated_at`, `deleted_at`; ไม่มี `user_id` และ field ของ sync
- [x] export เฉพาะข้อมูลของตัวตนที่ active — ไม่มีแถวของ Guest/User อื่นหลุด
- [x] repository API คืน JSON string; ตัวบันทึกไฟล์เป็น adapter บาง ๆ
- [x] ยกเลิกหน้าเลือกที่เก็บ → ไม่มีอะไรเกิดขึ้น; บันทึกไม่สำเร็จ → ข้อความชัดเจน
- [x] เทสต์ repository บน drift จริง: เนื้อหาครบ, owner isolation, ไม่มี `user_id`
- [x] widget tests: สำเร็จ, ยกเลิก, ล้มเหลว + semantics/ตัวอักษรใหญ่
- [x] ปิด standalone Manual Android smoke ของ Ticket 07: [07-export-json-android-smoke.md](07-export-json-android-smoke.md) — ไม่รันแยก; ย้ายไปทดสอบพร้อม Ticket 08 เป็น combined Export → Import round-trip smoke
- [x] Combined Ticket 07 + Ticket 08 Android smoke ผ่านตาม [08-import-json-android-smoke.md](08-import-json-android-smoke.md) เมื่อ 2026-10-06 — ครอบ export ไฟล์จริง, เปิดไฟล์, owner isolation, cancel, large text และ round-trip import
- [x] `flutter analyze` สะอาด · tests ผ่าน · coverage ≥ 80%
