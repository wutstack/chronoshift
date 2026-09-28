# 05: ตัวกระตุ้น sync อัตโนมัติ

**What to build:** User ไม่ต้องกดซิงก์เอง แอป sync ให้ตอนเปิด ตอนกลับเข้าแอป และไม่กี่วินาทีหลังแก้ข้อมูล โดยไม่ sync ซ้อนกัน และหยุดทันทีเมื่อตัวตนเปลี่ยน

**Blocked by:** 03: Tracer — "ซิงก์ตอนนี้" sync Project

**Status:** ready-for-agent

- [ ] sync เมื่อเปิดแอปหลัง identity resolve แล้ว (ไม่ทำให้ Splash ช้าลง)
- [ ] sync หลัง sign-in สำเร็จ (หลังตัดสินใจเรื่อง claim แล้ว)
- [ ] sync เมื่อแอป resume
- [ ] sync แบบ debounce ไม่กี่วินาทีหลังการเขียนครั้งล่าสุด
- [ ] มีได้ครั้งละหนึ่งรอบ; ตัวกระตุ้นระหว่างรอบรวมเป็นรอบถัดไปรอบเดียว
- [ ] sign out, confirmed revoke หรือ active owner เปลี่ยน → หยุด sync และไม่ push ภายใต้ตัวตนผิด
- [ ] ออฟไลน์ด้วย cached session → รอเงียบ ๆ ไม่ถือเป็น auth failure ไม่ spam error
- [ ] Guest ไม่มีการ sync อัตโนมัติ
- [ ] เทสต์ด้วย fake time + fake `SyncRemote` + fake `AuthRepository` ครอบทุกข้อข้างต้น
- [ ] `flutter analyze` สะอาด · tests ผ่าน · coverage ≥ 80%
