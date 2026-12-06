-- ช่องเตือนของนัดและบริการ กับวันตัดเงินล่าสุดของบริการ
-- (notification ticket 02 คู่กับ Drift schema v9)
--
-- reminder_minutes: เตือนก่อนนัดกี่นาที null = ไม่เตือน
-- alarm: ปลุกแบบนาฬิกาแทนแจ้งเตือนธรรมดา
-- reminder_days: เตือนก่อนวันตัดเงินกี่วัน (0 = วันที่ตัด) null = ไม่เตือน
-- last_billed_date: วันตัดเงินล่าสุดที่รู้ว่าตัดไปแล้ว null = ไม่รู้
--
-- ค่าตั้งต้นเท่ากับ migration v9 ของ Drift แถวเดิมทั้งสองฝั่งจึงตรงกันโดยไม่ต้อง
-- ซิงก์ใหม่ แถวเดิมของ last_billed_date เป็น null เพราะย้อนรู้ไม่ได้
--
-- RLS, trigger LWW และ grant ของสองตารางนี้เป็นระดับตาราง จึงคลุมคอลัมน์ใหม่
-- โดยไม่ต้องแก้อะไรเพิ่ม แอปรุ่นก่อน v9 ที่ upsert โดยไม่ส่งช่องเหล่านี้ได้
-- ค่าตั้งต้นตอนสร้าง และไม่ลบค่าเดิมตอนแก้ เพราะ upsert ของ PostgREST อัปเดต
-- เฉพาะคอลัมน์ที่ส่งมา
alter table public.events
  add column reminder_minutes integer default 15
    constraint events_reminder_minutes_range
      check (reminder_minutes is null or reminder_minutes between 1 and 1440),
  add column alarm boolean not null default false;

alter table public.subscriptions
  add column reminder_days integer default 1
    constraint subscriptions_reminder_days_range
      check (reminder_days is null or reminder_days between 0 and 30),
  add column last_billed_date date;
