# เงาการ์ดถูกตัดเป็นแถบเหลี่ยมใต้การ์ด

วันที่ตรวจ: 2026-12-05 · สถานะ: แก้ + ตรวจบน Pixel AVD (pop-bento ticket 02)

## อาการ

ธีมสว่างบนเครื่องจริง ใต้การ์ดงานแต่ละใบในหมวด "งานวันนี้" ของ Today มีแถบสีเทาขอบเหลี่ยม
เลยมุมมนของการ์ดออกมา ภาพจาก widget test ที่ความละเอียดต่ำมองแทบไม่เห็น ธีมมืดไม่เป็น
เพราะ `shadowCard` ของธีมมืดว่าง

## วิธีทำซ้ำ

1. ห่อการ์ดที่มี `BoxShadow` (`t.shadowCard` ของธีมสว่าง blur 24 เลื่อนลง 8) ด้วย
   `SizeTransition` แม้ `sizeFactor` จะค้างที่ 1
2. ดูบนเครื่องจริงในธีมสว่าง

## สาเหตุ (ยืนยันแล้ว)

`SizeTransition` ห่อลูกด้วย `ClipRect` เสมอ เงาที่ล้นกรอบของแถวถูกตัดตรงขอบล่างและขอบข้าง
เหลือเป็นแถบเหลี่ยม แถวงานของ Today ห่อทุกแถวด้วยโครงเดียวกันเพื่อให้ element เดิมถูกใช้ต่อ
ตอนแถวที่ติ๊กเริ่มยุบ (ช่องติ๊กจึงเด้งได้) แถวปกติจึงโดนตัดไปด้วย

## วิธีแก้

`_CollapsingRow` ใน `lib/features/today/presentation/widgets/today_sections.dart`
ใช้ `ClipRect(clipBehavior: ...)` + `Align(heightFactor: ...)` แทน `SizeTransition`
ตัดขอบ (`Clip.hardEdge`) เฉพาะแถวที่กำลังยุบ แถวปกติเป็น `Clip.none` ชนิดวิดเจ็ตเหมือนกัน
ทุกแถว element จึงยังถูกใช้ต่อ

แถวเลื่อนแนวนอนของหมวดใกล้ตัดเงินเจอเหตุเดียวกันจาก `SingleChildScrollView`
ตั้ง `clipBehavior: Clip.none` ได้เพราะแถวกว้างเต็มจอ ส่วนที่ล้นออกด้านข้างอยู่นอกจออยู่แล้ว

## แนวทางที่ลองแล้วไม่ได้ผล

ไม่มี

## ไฟล์ที่เกี่ยวข้อง

- `lib/features/today/presentation/widgets/today_sections.dart` (`_CollapsingRow`, `TodayChargeList`)
- `docs/done-tickets/pop-bento-tickets/02-today-and-shell-android-smoke.md`

## การตรวจยืนยัน

- `flutter test test/features/today` ผ่าน รวม "งานที่ติ๊กเห็นเครื่องหมายถูกก่อน แล้วยุบหายไป"
  ที่วัดความสูงของ `ClipRect` ของแถวระหว่างค้างและระหว่างยุบ
- ทำให้ไม่ค้างก่อนยุบ (`hold` เป็นศูนย์) เทสต์เดียวกันแดง
- Pixel AVD ธีมสว่าง หลังแก้การ์ดงานไม่มีแถบเหลี่ยมใต้การ์ด
