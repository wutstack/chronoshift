# drift เป็น source of truth, sync กับ Supabase เป็นงาน phase 2

v1 ต้องใช้งานได้จริงโดยไม่ต้องมีเน็ตและไม่มีระบบล็อกอิน (ดู ADR-0002) ทุกการอ่านและเขียนจึงวิ่งเข้า drift โดยตรง ไม่มี remote data source, ไม่มี `NetworkInfo` fallback, ไม่มี sync layer ใน v1 — repository implementation มีแค่ local data source ตัวเดียว

Supabase (`supabase_flutter`) ยังเป็น backend ที่เลือกไว้สำหรับ phase 2 ตอนที่ Google auth เข้ามา เพื่อไม่ให้ตอนนั้นต้อง migrate identity namespace ข้อมูล ทุกแถวใน drift ถือ **uuid v4 ที่สร้างฝั่ง client** เป็น primary key และถือ `updated_at` (UTC) ตั้งแต่ v1 ให้ตรงกับ `supabase/migrations/` — Auth/Account phase จะเพิ่ม local ownership (`user_id`) ก่อนตาม ADR-0004/`docs/spec-auth.md`; ส่วน sync แบบ last-write-wins ในอนาคตจึงเติม remote data source และ reconciliation logic โดยไม่ต้องเปลี่ยน primary key ของข้อมูลเดิม

## Consequences

- `connectivity_plus`, `NetworkInfo`, `dio` ไม่ต้องใส่ใน v1 (dio จะใส่ก็ต่อเมื่อมี API ภายนอกจริง ซึ่งตอนนี้ยังไม่มี)
- starter schema เดิมไม่ครบเทียบกับดีไซน์; Phase 2 จึงย้าย remote schema มา version ที่ `supabase/migrations/` และให้ Drift v7 เป็น canonical model
- v1 ยังบังคับ `events.end_time` ให้มีค่าเสมอ (schema ฝั่ง Supabase ให้เป็น null ได้) เพราะการตรวจนัดชนต้องใช้เวลาจบ — เป็นอีกจุดที่ต้องไล่ปรับให้ตรงกันตอนทำ sync
