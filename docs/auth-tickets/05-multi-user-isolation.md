# 05: พิสูจน์ multi-user isolation และ ownership integrity

**What to build:** ให้เครื่องเดียวสลับระหว่าง Guest, User A และ User B ได้โดยข้อมูลแต่ละชุดแยกจากกันชัดเจน ไม่มีการมองเห็นหรือแก้ไขข้อมูลข้าม owner และความสัมพันธ์ของ Task/Event กับ Project ไม่สามารถข้าม User ได้

**Blocked by:** 03: Claim ข้อมูล Guest เข้า User อย่างปลอดภัย; 04: Harden offline session และ revoked-session behavior

**Status:** ready-for-agent

- [ ] scenario A login → logout → Guest → B login → logout → A login ต้องคืน dataset ถูกชุดทุกครั้ง
- [ ] local data ของ User A และ User B ต้องยังอยู่หลัง logout และกลับมาเห็นได้เมื่อ User เดิม login
- [ ] Guest data ต้องแยกจาก User data และกลับมาเห็นได้เฉพาะตอน active owner เป็น Guest
- [ ] ไม่มี query/list/detail/form ใดใน Space, Time หรือ Sub ที่อ่านข้อมูล owner อื่นผ่านได้
- [ ] create/update/delete ทุก feature ต้อง enforce active owner อย่างสม่ำเสมอ
- [ ] Task/Event ห้ามอ้าง Project ของ owner อื่นทั้งจาก UI path และ repository/data path
- [ ] claim ของ User ใหม่ห้ามแตะข้อมูล User เก่าที่ค้างอยู่บนเครื่อง
- [ ] ไม่มี automatic reassignment เมื่อ switch owner, logout, revoke หรือ app restart
- [ ] มี integration-style local database tests ครอบ A/B/Guest isolation, cross-owner reference, logout/login roundtrip และ app restart
- [ ] มี presentation tests ครอบ Lens หลักอย่างน้อยหนึ่ง path ต่อ feature เพื่อยืนยันว่า UI ไม่ leak ข้อมูลข้าม owner

**เสร็จเมื่อ:** multi-user scenario บนเครื่องเดียวผ่านครบ · ไม่มี cross-owner read/write/reference · analyze/test ผ่าน · coverage ยัง ≥ 80%
