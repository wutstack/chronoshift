# Supabase Auth + Google เป็น identity provider โดย Guest ยังใช้งานได้

Phase 2 ใช้ Supabase Auth กับ Google OAuth เป็นแหล่ง identity เดียว เพื่อให้ User id เดียวกันนำไปใช้กับ RLS และ sync ภายหลังได้โดยไม่ต้อง bridge Firebase UID เพิ่มอีกชั้น แต่การมี auth จะไม่เปลี่ยน ChronoShift ให้เป็นแอปที่บังคับล็อกอิน: Guest ยังเปิด Space และใช้ข้อมูลบนเครื่องได้เต็มรูปแบบ ออฟไลน์ยังเข้า dataset เดิมของ User ที่เคยล็อกอินได้เมื่อยังพิสูจน์การ revoke ไม่ได้ และ Auth รอบนี้ยังไม่รวม remote data sync

## Consequences

- Firebase ที่มีอยู่ใช้สำหรับ distribution/analytics ได้ต่อ แต่ไม่ใช่เจ้าของ identity ของแอป
- หน้าเข้าสู่ระบบเป็นทางเลือกที่ผู้ใช้เปิดเอง ไม่ใช่ startup gate
- Supabase session จัดการโดย Supabase SDK; Drift ยังเป็น source of truth ของข้อมูลหลักจนกว่า spec sync จะเข้ามา
- Android เป็นแพลตฟอร์มแรกของ Google auth; การตั้งค่า OAuth สำหรับแพลตฟอร์มอื่นเลื่อนไปภายหลัง
