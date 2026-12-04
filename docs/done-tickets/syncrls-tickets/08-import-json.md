# 08: Import JSON

**What to build:** "นำเข้าข้อมูล" นำไฟล์จาก Export กลับเข้าชุดข้อมูลของตัวตนที่ใช้อยู่แบบรวมกับของเดิม ไฟล์เสียไม่ทำให้ข้อมูลเปลี่ยนแม้แต่แถวเดียว และสำหรับ User ข้อมูลที่นำเข้าขึ้น cloud ต่อ

**Blocked by:** 07: Export JSON

**Status:** done

- [x] ตรวจทั้งไฟล์ก่อน: format, version ที่รองรับ, รูปแบบ field, constraint ตาม drift — ผิดข้อใด → error ชัดเจน ไม่มีการเปลี่ยนแปลง
- [x] นำเข้าใน transaction เดียว
- [x] ทุกแถวเป็นของตัวตนที่ active (ไฟล์จาก Guest นำเข้า User ได้ และกลับกัน)
- [x] merge ตาม id ด้วย LWW บน `updated_at`: ไม่มี → เพิ่ม, ในไฟล์ใหม่กว่า → แทน, ไม่งั้นข้าม
- [x] id ที่มีอยู่แล้วภายใต้ owner อื่นบนเครื่อง → ข้ามและนับ ไม่ย้ายเจ้าของ
- [x] Task/Event ที่อ้าง Project ซึ่งไม่อยู่ในไฟล์และไม่ใช่ของตัวตนที่ active บนเครื่อง → นำเข้าไว้ในกล่องเข้า
- [x] แถวที่เปลี่ยนถูกตั้ง pending → User sync ขึ้น cloud ตามปกติ
- [x] แสดงผล: เพิ่ม / แก้ / ข้าม กี่รายการ
- [x] ยกเลิกหน้าเลือกไฟล์ → ไม่มีอะไรเกิดขึ้น
- [x] เทสต์ round-trip export → import, merge LWW, ไฟล์เสีย/เวอร์ชันไม่รองรับ (ไม่มีการเปลี่ยนแปลง), owner อื่นถูกข้าม, pending ถูกตั้ง
- [x] widget tests: ผลสรุป, error, ยกเลิก + semantics/ตัวอักษรใหญ่
- [x] Manual Android smoke ผ่านตาม [08-import-json-android-smoke.md](08-import-json-android-smoke.md) เมื่อ 2026-10-06 — รวม fresh-install Export → Import round-trip, LWW, owner re-stamp, invalid-file atomicity และ User import → cloud sync
- [x] `flutter analyze` สะอาด · tests ผ่าน · coverage ≥ 80%
