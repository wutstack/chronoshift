# 01: เพิ่ม local ownership โดยไม่ทำข้อมูล v1 หาย

**What to build:** ทำให้ ChronoShift แยกข้อมูลของ Guest และ User ได้ตั้งแต่ฐานข้อมูลบนเครื่อง โดยเพิ่ม owner ให้ Project, Task, Event และ Subscription แบบที่ข้อมูลเดิมจาก v1-v5 ยังอยู่ครบและเริ่มต้นเป็นข้อมูลของ Guest ผู้ใช้ยังเปิดแอปและใช้งานแบบ Guest ได้เหมือนเดิมทุก Lens

**Blocked by:** None (can start immediately)

**Status:** done

- [x] เพิ่ม ownership ให้ข้อมูลหลักทั้ง 4 ชนิด โดย `user_id = null` หมายถึง Guest และ UUID หมายถึง User ที่ล็อกอิน
- [x] migration จาก schema historical v1-v5 ต้องเป็น additive migration เท่านั้น ห้าม destructive fallback, drop/recreate table หรือทำข้อมูลเดิมหาย
- [x] ข้อมูลที่มีอยู่ก่อน migration ต้องยังอยู่ครบและมี owner เป็น Guest หลังอัปเกรด
- [x] repository/query ของ Space, Time และ Sub อ่านเฉพาะข้อมูลของ active owner เท่านั้น โดย Guest และแต่ละ User ไม่เห็นข้อมูลข้ามกัน
- [x] การสร้าง/แก้ Project, Task, Event และ Subscription ต้องบันทึก owner ของ active dataset อย่างสม่ำเสมอ
- [x] Task/Event ที่อ้าง Project ต้องอ้าง Project ที่มี owner เดียวกันเท่านั้น
- [x] การลบ Project ยังรักษากติกาเดิม: Task/Event ที่เกี่ยวข้องตกกลับ Inbox/ไม่สังกัด Project โดยไม่เปลี่ยน owner
- [x] Settings preference ที่เป็น device preference เช่น theme และการซ่อน Sub ไม่ถูกแยกตาม owner
- [x] มี migration test ครอบ historical schema ทุกเวอร์ชันที่รองรับและยืนยันว่าข้อมูลเดิมไม่หาย
- [x] มี repository/data tests ยืนยัน Guest/User isolation และ cross-owner project reference ถูกปฏิเสธ
- [x] พฤติกรรม UI เดิมใน Guest mode ยังเหมือน v1 และไม่มี login gate เพิ่มเข้ามาใน ticket นี้

**เสร็จเมื่อ:** migration ผ่านทุก historical schema · analyze/test ผ่าน · coverage ยัง ≥ 80% · เปิดแอปหลังอัปเกรดแล้วข้อมูล v1 เดิมยังเห็นครบใน Guest dataset
