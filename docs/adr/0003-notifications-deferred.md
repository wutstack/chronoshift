# การแจ้งเตือนไม่อยู่ใน v1

> ถูกแทนที่โดย ADR-0010 เมื่อ 2026-12-06 — ดีไซน์ช่องตั้งเตือนในฟอร์มนัดและฟอร์ม Subscription อนุมัติแล้ว งานอยู่ที่ `docs/notification-tickets/`

`spec/CONTEXT.md` เขียนว่า local notification เป็น "หัวใจของแอป" แต่ transcript ต้นทางของดีไซน์ (`spec/chats/chat1.md` บรรทัด 102) ระบุการแจ้งเตือนไว้ใน phase 2 ร่วมกับการลากแถบ Gantt, task dependencies และการ export ข้อมูล และตัวดีไซน์เองก็ **ไม่มีช่องตั้งเวลาเตือนอยู่ในฟอร์มใดเลย** ทั้ง Task, Event และ Subscription

เมื่อ UI ไม่มีทางให้ผู้ใช้ตั้งค่าเตือนได้ การใส่ `flutter_local_notifications` + `timezone` + `flutter_timezone` เข้ามาใน v1 จะได้แค่ infrastructure ที่ไม่มีใครเรียก พร้อมภาระ permission กับ rolling-window 64 รายการของ iOS ติดมาฟรี ๆ จึงตัดออกทั้งชุด และให้ phase 2 ออกแบบ UI ตั้งเตือนก่อน แล้วค่อยเพิ่ม service ทีหลัง
