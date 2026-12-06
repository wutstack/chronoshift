# sheet หดตามรายการระหว่างค้นหา

วันที่ตรวจ: 2026-12-06 · สถานะ: แก้แล้ว มี automated regression และตรวจบน Pixel AVD

## อาการ

ตัวเลือกไอคอนบริการ (pop-bento ticket 11) เปิดมาสูงเกือบเต็มจอ พิมพ์คำค้น "icl" แล้วรายการเหลือสองตัว sheet หดลงเหลือครึ่งจอทันที ลบคำค้นแล้วยืดกลับ ทุกตัวที่พิมพ์ sheet กระตุกขึ้นลง ช่องค้นหาที่กำลังพิมพ์ก็ขยับตำแหน่งตาม

## วิธีทำซ้ำ

1. Sub → ปุ่ม + → แตะไอคอนข้างช่องชื่อ
2. แตะช่อง "ค้นหาบริการ เช่น Netflix" แล้วพิมพ์ `icl`
3. ดูตำแหน่งหัว "เลือกไอคอน" ก่อนและหลังพิมพ์

## หลักฐาน

`uiautomator dump` ก่อนแก้: หัว "เลือกไอคอน" ย้ายจากด้านบนของจอลงมาเกือบครึ่งจอหลังพิมพ์ (ภาพหน้าจอใน smoke ข้อ 4 ของ `docs/done-tickets/pop-bento-tickets/11-service-icon-ui-and-sub-form-android-smoke.md`) หลังแก้หัวอยู่ `[54,382][1082,472]` ทั้งก่อนและหลังพิมพ์

## สาเหตุ

ยืนยันจากโค้ด: `SheetShell` วาง `Column(mainAxisSize: MainAxisSize.min)` มี `Flexible` ครอบส่วนที่เลื่อนได้ และจำกัดแค่ความสูงสูงสุด (90% ของจอ) sheet จึงสูงเท่าเนื้อหาเสมอ ฟอร์มอื่นเนื้อหาไม่เปลี่ยนจำนวนระหว่างพิมพ์จึงไม่เห็นอาการนี้ ตัวเลือกไอคอนเป็น sheet แรกที่กรองรายการตามคำค้น

## วิธีแก้

เพิ่ม `SheetShell(fill: true)`: ความสูงขั้นต่ำเท่าความสูงสูงสุด และใช้ `Expanded` แทน `Flexible` แถบปุ่มจึงอยู่ล่างสุดเสมอแม้เนื้อหาสั้น ตัวเลือกไอคอนตั้ง `fill: true` sheet อื่นยังสูงตามเนื้อหาเหมือนเดิม

sheet ใหม่ที่มีรายการกรองหรือเนื้อหาที่สั้นลงได้ระหว่างใช้งาน ให้ตั้ง `fill: true` ตั้งแต่แรก

## แนวทางที่ลองแล้วไม่ได้ผล

ไม่มี

## ไฟล์ที่เกี่ยวข้อง

- [app_sheet.dart](../../lib/core/widgets/app_sheet.dart) (`SheetShell.fill`)
- [service_icon_picker.dart](../../lib/features/sub/presentation/widgets/service_icon_picker.dart)
- [service_icon_picker_test.dart](../../test/features/sub/presentation/service_icon_picker_test.dart) เทสต์ "รายการสั้นลงแล้ว sheet ไม่หดตาม ไม่กระตุกระหว่างพิมพ์"

## การตรวจยืนยัน

```powershell
fvm flutter test test/features/sub/presentation/service_icon_picker_test.dart --plain-name "ไม่หดตาม"
```

ผลรอบที่แก้: ผ่าน และเอา `fill: true` ออกจากตัวเลือกแล้วเทสต์นี้แดง
