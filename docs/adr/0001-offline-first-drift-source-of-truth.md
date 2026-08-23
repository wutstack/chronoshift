# drift เป็น source of truth, sync กับ Supabase เป็นงาน phase 2

v1 ต้องใช้งานได้จริงโดยไม่ต้องมีเน็ตและไม่มีระบบล็อกอิน (ดู ADR-0002) ทุกการอ่านและเขียนจึงวิ่งเข้า drift โดยตรง ไม่มี remote data source, ไม่มี `NetworkInfo` fallback, ไม่มี sync layer ใน v1 — repository implementation มีแค่ local data source ตัวเดียว

Supabase (`supabase_flutter`) ยังเป็น backend ที่เลือกไว้สำหรับ phase 2 ตอนที่ Google auth เข้ามา เพื่อไม่ให้ตอนนั้นต้อง migrate ข้อมูล ทุกแถวใน drift ถือ **uuid v4 ที่สร้างฝั่ง client** เป็น primary key และถือ `updated_at` (UTC) ตั้งแต่ v1 ให้ตรงกับ `supabase_schema.sql` — sync แบบ last-write-wins ในอนาคตจึงเป็นการเติม remote data source กับคอลัมน์ `user_id` เท่านั้น ไม่ต้องรื้อ schema

## Consequences

- `connectivity_plus`, `NetworkInfo`, `dio` ไม่ต้องใส่ใน v1 (dio จะใส่ก็ต่อเมื่อมี API ภายนอกจริง ซึ่งตอนนี้ยังไม่มี)
- `supabase_schema.sql` ในบันเดิลยังไม่ครบเทียบกับดีไซน์ (task.detail/note, subscription.category/payment/account/auto_renew/note, billing cycle แบบ daily, สีโปรเจกต์แบบ custom hex) — drift schema ของ v1 ยึดตามดีไซน์ และต้องไล่แก้ `supabase_schema.sql` ให้ตรงกันตอนทำ sync
- v1 ยังบังคับ `events.end_time` ให้มีค่าเสมอ (schema ฝั่ง Supabase ให้เป็น null ได้) เพราะการตรวจนัดชนต้องใช้เวลาจบ — เป็นอีกจุดที่ต้องไล่ปรับให้ตรงกันตอนทำ sync
