# 04: ขยาย sync ไป Task / Event / Subscription

**What to build:** "ซิงก์ตอนนี้" sync ข้อมูลครบทั้งชุดของ User ข้ามเครื่องได้ รวมกรณีลบ Project บนเครื่องหนึ่งขณะอีกเครื่องเพิ่ม Task เข้าไป และแถวที่ server ปฏิเสธไม่ทำให้ทั้งรอบค้าง

**Blocked by:** 03: Tracer — "ซิงก์ตอนนี้" sync Project

**Status:** done

- [x] Task, Event, Subscription push/pull ด้วยกติกาเดียวกับ Project
- [x] Project ถูก push และ pull ก่อน Task/Event เสมอ
- [x] ลบ Project บนเครื่อง A → Task/Event ของมันไปกล่องเข้าบนเครื่อง B หลัง sync
- [x] A ลบ Project ตอนออฟไลน์ ขณะ B เพิ่ม Task เข้า Project นั้น → หลัง sync ทั้งสองเครื่อง Task อยู่ในกล่องเข้า ไม่หาย
- [x] claim Guest data แล้ว sync → แถวที่ claim ขึ้น cloud
- [x] แถวที่ server ปฏิเสธค้าง pending บนเครื่อง ไม่ถูกทิ้ง แถวอื่นในรอบเดียวกัน sync ต่อได้
- [x] สถานะแสดง "ซิงก์ไม่สำเร็จบางรายการ" พร้อมจำนวนแถวที่ยังไม่ขึ้น
- [x] เทสต์สองเครื่องครอบทั้งสี่ตาราง รวม edit/edit, edit/delete, Project ถูกลบ + Task ใหม่, rejected row
- [x] contract check กับ Supabase local ครอบทั้งสี่ตาราง
- [x] `flutter analyze` สะอาด · tests ผ่าน · coverage ≥ 80%
- [x] Manual Android smoke: `04-sync-all-tables-android-smoke.md`
