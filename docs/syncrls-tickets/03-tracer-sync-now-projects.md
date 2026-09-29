# 03: Tracer — "ซิงก์ตอนนี้" sync Project

**What to build:** User ที่ล็อกอินกด "ซิงก์ตอนนี้" ใน Account แล้ว Project ของตัวเองขึ้น cloud และ Project จาก cloud (เช่นที่สร้างจากอีกเครื่อง) ลงมาในเครื่อง พร้อมเห็นสถานะ sync เป็นเส้นทางครบวงจรแรกผ่านทุกชั้น — เฉพาะ Project

**Blocked by:** 01: Soft delete + sync_pending + migration v7; 02: Supabase schema + RLS + pgTAP ใน CI

**Status:** done

- [x] มี seam `SyncRemote`: `push(table, rows)` คืนผลรายแถว (accepted / rejected + เหตุผล) และ `pullSince(table, cursor)` คืนแถวรวม tombstone
- [x] แถวที่ server ข้ามเพราะเก่ากว่า นับเป็น accepted (ล้าง pending ได้ เพราะ pull จะนำเวอร์ชันใหม่ลงมา)
- [x] ถ้า batch ล้มทั้งก้อน ตัวจริงบน Supabase ลองใหม่ทีละแถวเพื่อแยกแถวที่ถูกปฏิเสธ
- [x] pull แบ่งหน้า และอ่านย้อนหลัง cursor เป็นช่วงเหลื่อมเล็กน้อย กันแถวจาก transaction ที่ commit ช้าหล่นหาย
- [x] fake `SyncRemote` ในหน่วยความจำ ทำ LWW ฝั่ง server และแยก owner เหมือนของจริง
- [x] implementation จริงบน Supabase + contract check ชุด scenario เดียวกันรันกับ Supabase local
- [x] sync หนึ่งรอบ = push แถว pending ของ active User แล้ว pull ตั้งแต่ cursor
- [x] push ล้าง pending เฉพาะแถวที่ `updated_at` ไม่เปลี่ยนระหว่าง push
- [x] pull ใช้ LWW: ไม่มี → insert, remote ใหม่กว่า → แทน, ไม่งั้นข้าม; แถวที่ถูกแทนจาก pull ถูกล้าง pending
- [x] แถวจาก remote ที่ id ซ้ำกับแถวของ owner อื่นบนเครื่อง → ข้ามและนับ ไม่ย้ายเจ้าของ
- [x] cursor เก็บในตารางของ ticket 01 และเลื่อนใน transaction เดียวกับแถวที่ pull; ไม่มี cursor = pull ทั้งหมด (= first-sync merge บนเครื่องใหม่) ไม่ dedupe ตามชื่อ
- [x] sync ทำงานเฉพาะเมื่อ active owner เป็น User; ไม่อ่าน/เขียนแถวของ Guest หรือ User อื่นบนเครื่อง
- [x] ข้อผิดพลาดเครือข่ายจบรอบแบบ "ไม่สำเร็จ" ไม่ถูกตีความเป็น sign out
- [x] Account ใน Settings แสดง "ซิงก์ล่าสุด …", กำลังซิงก์, "ซิงก์ไม่สำเร็จ · ลองอีกครั้ง" และปุ่ม "ซิงก์ตอนนี้"; Guest ไม่เห็นส่วนนี้
- [x] เทสต์สองเครื่อง (drift สองก้อน + fake remote ก้อนเดียว): สร้าง/แก้/ลบ Project ข้ามเครื่อง, แก้ชนกัน (ใหม่กว่าชนะ), ลบกับแก้ (ใหม่กว่าชนะ), first-sync merge, แก้ระหว่าง push, นาฬิกาเพี้ยนแล้ว pull ยังครบ
- [x] widget tests สถานะ sync ครบทุกสถานะ + semantics, ตัวอักษรใหญ่, reduced motion
- [x] `flutter analyze` สะอาด · tests ผ่าน · coverage ≥ 80%
- [x] Manual Android smoke ผ่านตาม `03-tracer-sync-now-projects-android-smoke.md` — 2026-09-29
