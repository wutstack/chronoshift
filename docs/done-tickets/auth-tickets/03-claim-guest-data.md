# 03: Claim ข้อมูล Guest เข้า User อย่างปลอดภัย

**What to build:** หลัง Google sign-in สำเร็จ ถ้ามีข้อมูล Guest อยู่บนเครื่อง ให้ผู้ใช้ตัดสินใจก่อนว่าจะเชื่อมข้อมูลนั้นกับ User หรือไม่ และถ้าเลือกเชื่อมต้องย้าย ownership ของ Project, Task, Event และ Subscription แบบ transaction เดียวทั้งหมดหรือไม่เปลี่ยนเลย

**Blocked by:** 02: เพิ่ม Google sign-in และ Account UI แบบไม่บังคับล็อกอิน

**Status:** done

- [x] ตรวจว่ามี Guest-owned data ที่ยังไม่ได้ claim อยู่หรือไม่หลัง sign-in สำเร็จ
- [x] ถ้ามี Guest data ให้แสดงคำถามยืนยันก่อน claim โดยบอก identity ของ User ที่กำลังจะรับข้อมูล
- [x] ถ้าผู้ใช้ยืนยัน claim ให้เปลี่ยน owner ของ Project, Task, Event และ Subscription ทั้งหมดใน transaction เดียว
- [x] claim ต้อง update เฉพาะแถวที่ยังเป็น Guest เท่านั้น และห้ามเปลี่ยน owner ของข้อมูล User อื่น
- [x] ความสัมพันธ์ Project ↔ Task/Event ต้องยังถูกต้องหลัง claim และต้องไม่มี cross-owner reference
- [x] ถ้า transaction claim ล้มเหลว ห้ามเกิด half-claimed state และยังไม่ activate User dataset โดยอัตโนมัติ
- [x] หลัง claim ล้มเหลว ผู้ใช้ต้อง retry ได้ หรือเลือกใช้ User โดยไม่เชื่อม Guest data ได้
- [x] ถ้าผู้ใช้ปฏิเสธ claim ให้ Guest data อยู่ครบแบบเดิม และ activate dataset ของ User โดยไม่แตะข้อมูล Guest
- [x] เมื่อ User เดิมกลับมา login อีกครั้ง ต้องไม่ถาม claim ซ้ำกับข้อมูลที่เป็นของ User อยู่แล้ว
- [x] User B ต้องเห็น prompt เฉพาะ Guest data ที่ยังเป็น Guest จริง ไม่เห็นหรือ claim ข้อมูลของ User A
- [x] มี transaction/data tests ครอบ success, rollback, decline, retry, second-user และ no-op เมื่อไม่มี Guest data
- [x] มี presentation test ยืนยันว่า owner/dataset ไม่เปลี่ยนก่อน flow claim/decline จบชัดเจน
- [x] มี manual Android smoke-test สำหรับ claim/decline/restart/multi-user และทดสอบผ่านบนเครื่องจริงหรือ tester build

**Manual smoke checklist:** `docs/done-tickets/auth-tickets/03-claim-guest-data-android-smoke.md`

**เสร็จเมื่อ:** claim มี atomicity ครบทั้ง 4 ตาราง · decline/retry ปลอดภัย · ไม่มีข้อมูลข้าม User · analyze/test ผ่าน · coverage ยัง ≥ 80% · manual Android smoke ผ่าน
