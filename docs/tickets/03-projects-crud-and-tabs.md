# 03: โปรเจกต์ — สร้าง แก้ไข ลบ และแถบกรอง

**What to build:** ผู้ใช้กด "+ โปรเจกต์" ที่หัวหน้า Space แล้วกรอกชื่อ เลือกสีจากหกสีที่เตรียมไว้หรือเลือกสีเอง กำหนดวันเริ่ม–วันจบ แล้วบันทึก โปรเจกต์โผล่เป็นหัวข้อกลุ่มใน Space พร้อมจุดสีและช่วงวันที่ และโผล่เป็นแท็บกรองด้านบนที่แตะแล้วเห็นเฉพาะโปรเจกต์นั้น แตะไอคอนแก้ไขที่หัวกลุ่มเพื่อแก้หรือลบ ข้อมูลอยู่รอดหลังปิดแอป

**Blocked by:** 01

**Status:** ready-for-agent

- [ ] drift database เปิดจาก path_provider พร้อมตาราง projects (id uuid ที่ client สร้าง, name, color, start_date, end_date, created_at, updated_at UTC)
- [ ] **นโยบาย migration**: ตั้ง schemaVersion และเขียน migration ที่ "เพิ่มตารางใหม่" ได้ทีละตัว (ticket 04/08/10 จะเพิ่มอีกสามตาราง) **ห้ามใช้ destructiveFallback** เพราะจะล้างข้อมูลของคนที่ใช้แอปอยู่ระหว่างพัฒนา
- [ ] domain: entity Project (freezed), ProjectRepository contract, use case list / create / update / delete — **การอ่านคืนเป็น `Stream` จาก `watch()` ของ drift ไม่ใช่ `Future`** เพราะข้อมูลชุดเดียวกันถูกแสดงหลาย Lens พร้อมกัน ให้ drift เป็นตัวกระจายการเปลี่ยนแปลงแทนการยิง event รีโหลดข้ามฟีเจอร์ (ticket นี้เป็นตัวตั้งแบบให้ repository ที่เหลือ)
- [ ] data: ProjectRepositoryImpl บน drift DAO พร้อม map entity ↔ row
- [ ] presentation: bloc ของโปรเจกต์, bottom sheet ฟอร์มโปรเจกต์ (ชื่อ สี วันเริ่ม วันจบ), ปุ่มบันทึก disable เมื่อชื่อว่าง, ปุ่มลบเฉพาะตอนแก้ไข
- [ ] **สร้าง widget ที่ใช้ร่วมกันไว้ใน `core/widgets` เพราะ ticket 04/08/10 จะใช้ซ้ำทั้งหมด**: โครง bottom sheet (มือจับ ปิดด้วยการแตะฉากหลัง สูงไม่เกิน 90% เนื้อในเลื่อนได้), แถบปุ่มบันทึก/ลบด้านล่าง, ช่องเลือกวันที่, จุดสีโปรเจกต์
- [ ] ช่องเลือกวันที่ใช้ showDatePicker กับ locale th — **ตัว picker จะแสดงปี ค.ศ. ซึ่งยอมรับได้ใน v1** ส่วนค่าที่แสดงในช่องและทุกที่ในแอปต้องเป็น พ.ศ. ผ่านตัวช่วยจาก ticket 01
- [ ] บังคับ วันจบ ≥ วันเริ่ม ที่ชั้น domain (`supabase_schema.sql` มี CHECK ข้อนี้อยู่ ถ้าปล่อยผ่านจะพังตอนต่อ backend) — UI แจ้งเตือนแทนการบันทึกค่าที่ผิด
- [ ] แถบแท็บกรองเลื่อนแนวนอนได้ มีแท็บ "ทั้งหมด" นำหน้าเสมอ แท็บที่เลือกอยู่ต่างจากแท็บอื่นทั้งสีและกรอบ
- [ ] เลือกสีเองได้แบบ hex นอกเหนือจากหกสีมาตรฐาน และแสดงผลถูกต้องทั้งธีมสว่างและมืด
- [ ] หมายเหตุ: ticket นี้แสดงหัวกลุ่มของทุกโปรเจกต์เพื่อให้เห็นผลงาน แต่ ticket 04 จะเปลี่ยนเป็นซ่อนกลุ่มที่ไม่มีงานในมุมมอง "ทั้งหมด" ตามดีไซน์
- [ ] เทสต์: use case ทุกตัว, repository กับ drift in-memory, bloc ทุก event → state, widget test ของฟอร์มและแถบแท็บ

**ดีไซน์อ้างอิง:** `space.jsx` → `ProjectTabs` `GroupHeader` · `sheet.jsx` → `AddSheet` (kind = project) `Field` `SaveBar` `inputBase` · `ui.jsx` → `Sheet` `Dot` · `data.jsx` → `PROJECT_COLORS` `colorOf`

**เสร็จเมื่อ:** `flutter analyze` สะอาด · `flutter test` ผ่านทั้งหมด · coverage ยัง ≥ 80%
