# 09: Delete Account

**What to build:** User กด "ลบบัญชี" ใน Account เห็นว่าจะลบอะไรบ้าง ได้รับข้อเสนอให้ส่งออกข้อมูลก่อน ยืนยันซ้ำ แล้วบัญชีกับข้อมูลทั้งหมดบน cloud และบนเครื่องของ User นั้นถูกลบ แอปกลับเป็น Guest โดยข้อมูลของ Guest และ User อื่นบนเครื่องยังอยู่ครบ

**Blocked by:** 02: Supabase schema + RLS + pgTAP ใน CI; 03: Tracer — "ซิงก์ตอนนี้" sync Project; 07: Export JSON

**Status:** ready-for-agent

- [ ] `AuthRepository` มี `deleteAccount()` เรียก `delete_my_account()` แล้วล้าง session เฉพาะบนเครื่อง (sign out ฝั่ง server จะล้มเพราะ User ไม่มีแล้ว)
- [ ] ลำดับ UI: อธิบายสิ่งที่จะถูกลบ → เสนอ "ส่งออกข้อมูล" → ยืนยันซ้ำแบบ explicit → ลบ
- [ ] ออฟไลน์ → ปุ่มลบใช้ไม่ได้พร้อมคำอธิบาย
- [ ] server สำเร็จ → ลบแถว local ทั้งหมดของ User นั้นและ sync cursor ของเขาใน transaction เดียว → active owner เป็น Guest
- [ ] server ล้มเหลว → ข้อมูล local และ session ไม่ถูกแตะ มีปุ่มลองอีกครั้ง
- [ ] ข้อมูล Guest และ User อื่นบนเครื่องไม่ถูกแตะ
- [ ] sync หยุดก่อนลบ ไม่มี push หลังบัญชีถูกลบ
- [ ] Guest ไม่เห็นปุ่มลบบัญชี
- [ ] เทสต์ drift จริง: ลบเฉพาะแถวของ User นั้น; เทสต์ cubit/widget ด้วย fake `AuthRepository`: สำเร็จ, เครือข่ายล้ม, server error, ยกเลิกแต่ละขั้น + semantics/ตัวอักษรใหญ่/reduced motion
- [ ] Android smoke บน Supabase จริง: ลบแล้วแถวบน cloud หายหมด, เครื่องกลับเป็น Guest, ล็อกอิน Google เดิมอีกครั้งได้บัญชีใหม่ที่ว่าง
- [ ] `flutter analyze` สะอาด · tests ผ่าน · coverage ≥ 80%
