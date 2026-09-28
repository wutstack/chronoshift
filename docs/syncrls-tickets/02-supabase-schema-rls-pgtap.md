# 02: Supabase schema + RLS + pgTAP ใน CI

**What to build:** ฝั่ง cloud มี schema ที่ตรงกับ drift ทุกคอลัมน์และทุก constraint ป้องกันด้วย RLS ให้ User แตะได้เฉพาะแถวของตัวเอง server บังคับ last-write-wins เอง และมี RPC ลบบัญชี ทั้งหมดถูกพิสูจน์ด้วยเทสต์ฐานข้อมูลที่รันใน CI

**Blocked by:** None (can start immediately — ทำคู่ขนานกับ 01 ได้)

**Status:** ready-for-agent

- [ ] schema เก็บเป็น migration ที่ Supabase CLI จัดการในรีโป; ลบ `spec/supabase_schema.sql` และแก้เอกสารที่อ้างถึง
- [ ] ตาราง projects / tasks / events / subscriptions mirror drift v7: ความยาว, enum (ชื่อตาม drift) เป็น text + check, ช่วงวันที่, `price` เป็น `double precision` (ตรงกับ `real` ของ drift ไม่ปัดเศษ ไม่มีเพดาน), วันที่เป็น `date`, เวลาในวันเป็น `time`, สี hex custom
- [ ] ทุกตารางมี `user_id` (not null, default `auth.uid()`, cascade จาก `auth.users`), `updated_at` (จาก client), `deleted_at`, `server_updated_at` (trigger ตั้งทุก insert/update)
- [ ] trigger `before update` ข้ามแถวที่ `updated_at` เก่ากว่าหรือเท่ากับแถวที่มีอยู่ โดยไม่ถือเป็น error
- [ ] RLS เปิดทุกตาราง, policy จำกัด `auth.uid() = user_id`; anon ไม่มีสิทธิ์; client ไม่มีสิทธิ์ hard delete
- [ ] Task/Event อ้าง Project ของ User อื่นไม่ได้
- [ ] `delete_my_account()` เป็น `security definer` ลบเฉพาะ `auth.uid()` และข้อมูลตามไปด้วย cascade; ตั้ง `search_path` ตายตัว; execute ให้เฉพาะ `authenticated` (revoke จาก `public`, `anon`)
- [ ] pgTAP ครอบ: A อ่าน/เขียน/อัปเดตของ B ไม่ได้, anon ไม่เห็นอะไร, constraint ตรง drift, stale update ถูกข้าม, cross-owner Project reference ถูกปฏิเสธ, `delete_my_account()` ลบเฉพาะผู้เรียก
- [ ] CI รัน Supabase local (Docker) + pgTAP และล้มเมื่อเทสต์แดง
- [ ] พิสูจน์ว่าเทสต์กัดจริง: ถอด policy หนึ่งตัวหรือ trigger LWW ออกแล้ว pgTAP ต้องแดง
- [ ] มีขั้นตอน apply migration ไปยัง Supabase project จริงในเอกสาร
