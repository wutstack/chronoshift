# 06: Android smoke — sync สองเครื่อง

**What to build:** พิสูจน์บนเครื่องจริงสองเครื่องกับ Supabase project จริงว่า Sync ทำงานตามที่สัญญาไว้ในสถานการณ์ใช้งานจริง

**Blocked by:** 04: ขยาย sync ไป Task / Event / Subscription; 05: ตัวกระตุ้น sync อัตโนมัติ

**Status:** ready-for-agent

- [ ] migration จาก ticket 02 ถูก apply ไป Supabase project จริงแล้ว
- [ ] เขียน checklist smoke ในโฟลเดอร์นี้ ครอบ:
  - [ ] เครื่อง A สร้าง Project/Task/Event/Subscription → เครื่อง B เห็นหลัง sync
  - [ ] แก้ Task เดียวกันสองเครื่อง → ตัวที่แก้ทีหลังชนะทั้งสองเครื่อง
  - [ ] ลบบนเครื่องหนึ่ง แก้อีกเครื่องทีหลัง → ตัวที่ทีหลังชนะ
  - [ ] ลบ Project → Task/Event ไปกล่องเข้าบนอีกเครื่อง
  - [ ] ปิดเน็ต แก้หลายอย่าง เปิดเน็ต → ขึ้น cloud อัตโนมัติ
  - [ ] Guest claim แล้วข้อมูลขึ้น cloud; ข้อมูล Guest ที่ไม่ claim ไม่ขึ้น
  - [ ] ติดตั้งใหม่/เครื่องใหม่ ล็อกอิน → ข้อมูลลงมาครบ
  - [ ] User B บนเครื่องเดียวกันไม่เห็นและไม่ push ข้อมูลของ User A
  - [ ] สถานะ sync ใน Settings ถูกต้องทุกสถานะ
- [ ] ผู้ใช้ยืนยัน smoke ผ่านครบ บันทึกวันที่
- [ ] บั๊กที่เจอถูกแก้และบันทึกใน `docs/troubleshooting/` ตามกติกา
