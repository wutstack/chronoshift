# 07: Export JSON

**What to build:** ทั้ง Guest และ User กด "ส่งออกข้อมูล" ใน Settings แล้วได้ไฟล์ JSON ข้อมูลทั้งชุดของตัวตนที่ใช้อยู่ บันทึกไว้ที่ที่เลือกเองได้

**Blocked by:** 01: Soft delete + sync_pending + migration v7

**Status:** ready-for-agent

- [ ] เพิ่ม dependency `file_picker` ตัวเดียว (อนุมัติแล้วใน spec)
- [ ] ไฟล์มี `format`, `version`, `exportedAt` และ projects / tasks / events / subscriptions
- [ ] แถวมี domain fields, `updated_at`, `deleted_at`; ไม่มี `user_id` และ field ของ sync
- [ ] export เฉพาะข้อมูลของตัวตนที่ active — ไม่มีแถวของ Guest/User อื่นหลุด
- [ ] repository API คืน JSON string; ตัวบันทึกไฟล์เป็น adapter บาง ๆ
- [ ] ยกเลิกหน้าเลือกที่เก็บ → ไม่มีอะไรเกิดขึ้น; บันทึกไม่สำเร็จ → ข้อความชัดเจน
- [ ] เทสต์ repository บน drift จริง: เนื้อหาครบ, owner isolation, ไม่มี `user_id`
- [ ] widget tests: สำเร็จ, ยกเลิก, ล้มเหลว + semantics/ตัวอักษรใหญ่
- [ ] Android smoke: export แล้วเปิดไฟล์ได้จริง
- [ ] `flutter analyze` สะอาด · tests ผ่าน · coverage ≥ 80%
