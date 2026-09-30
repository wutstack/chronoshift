# 05: ตัวกระตุ้น sync อัตโนมัติ

**What to build:** User ไม่ต้องกดซิงก์เอง แอป sync ให้ตอนเปิด ตอนกลับเข้าแอป และไม่กี่วินาทีหลังแก้ข้อมูล โดยไม่ sync ซ้อนกัน และหยุดทันทีเมื่อตัวตนเปลี่ยน

**Blocked by:** 03: Tracer — "ซิงก์ตอนนี้" sync Project

**Status:** done

- [x] sync เมื่อเปิดแอปหลัง identity resolve แล้ว (ไม่ทำให้ Splash ช้าลง)
- [x] sync หลัง sign-in สำเร็จ (หลังตัดสินใจเรื่อง claim แล้ว)
- [x] sync เมื่อแอป resume
- [x] sync แบบ debounce ไม่กี่วินาทีหลังการเขียนครั้งล่าสุด
- [x] มีได้ครั้งละหนึ่งรอบ; ตัวกระตุ้นระหว่างรอบรวมเป็นรอบถัดไปรอบเดียว
- [x] sign out, confirmed revoke หรือ active owner เปลี่ยน → หยุด sync และไม่ push ภายใต้ตัวตนผิด
- [x] ออฟไลน์ด้วย cached session → รอเงียบ ๆ ไม่ถือเป็น auth failure ไม่ spam error
- [x] Guest ไม่มีการ sync อัตโนมัติ
- [x] เทสต์ด้วย fake time + fake `SyncRemote` + fake `AuthRepository` ครอบทุกข้อข้างต้น
- [x] `flutter analyze` สะอาด · tests ผ่าน · coverage ≥ 80%
- [x] Manual Android smoke ตาม `05-auto-sync-triggers-android-smoke.md`
