# Sync ใช้ soft delete, LWW ด้วยเวลา client และ pull ด้วย cursor ของ server

Phase 2 sync ข้อมูลของ User ที่ active ระหว่าง drift กับ Supabase แบบ push/pull ไม่ใช้ Realtime ทุกตารางทั้งสองฝั่งมี `deleted_at` (soft delete) แทนการลบแถวจริง เพื่อให้การลบเดินทางข้ามเครื่องได้และถูกตัดสินด้วยกติกาเดียวกับการแก้ไข: แถวที่ `updated_at` (เวลา client, UTC) ใหม่กว่าชนะ ไม่ว่าจะเป็นการแก้หรือการลบ ส่วนการ pull ใช้ `server_updated_at` ที่ trigger ฝั่ง Postgres ประทับให้เป็น cursor เพราะถ้าใช้เวลา client เป็น cursor แถวจะหล่นหายเมื่อนาฬิกาเครื่องเพี้ยน

ทางเลือกที่ไม่เลือก: ตาราง `deletions` แยก (สองกลไกที่ต้องคอยทำให้ตรงกัน), เวลา server เป็นผู้ตัดสิน LWW (การแก้ตอนออฟไลน์จะแพ้การแก้ที่ push ทีหลังแม้เกิดก่อน), Realtime (แอปส่วนตัวแทบไม่มีการแก้พร้อมกันหลายเครื่อง)

## Consequences

- ทุก query อ่านต้องกรอง `deleted_at is null`; Guest ใช้ soft delete เหมือนกันเพื่อไม่ให้มีสองเส้นทาง
- เครื่องที่นาฬิกาเดินเร็วชนะ LWW ได้ ยอมรับเพราะแอปผู้ใช้คนเดียว
- tombstone ฝั่ง server เก็บถาวร; Delete Account เป็นทางเดียวที่ลบแถวจริง
