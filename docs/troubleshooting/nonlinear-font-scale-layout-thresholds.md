# เกณฑ์ "จอกว้างพอไหม" ไม่ทำงานเมื่อ Android ขยายตัวอักษรแบบไม่เป็นเส้นตรง

วันที่ตรวจ: 2026-12-04 · สถานะ: แก้ + automated regression + ตรวจบน Pixel AVD (Android 16) · พบระหว่าง Android smoke ของ today-tickets/02

## อาการ

บนเครื่องจริงที่ตั้งขนาดตัวอักษร 1.3 เท่า (จำลองจอกว้าง 320dp ด้วย `adb shell wm density 640` บนจอ 1280px):

| จุด | อาการ |
| --- | --- |
| หัวจอ Space | ชื่อหน้าถูกตัดเป็น "งานของ…", คำบรรยายหัก "โปรเจ/กต์", ปุ่ม "+ โปรเจกต์" ยังมีคำ |
| หัวจอ Today | ชื่อหน้าถูกตัดเป็น "4 ธ.ค. 25…", ป้าย "● Today" ยังอยู่ |
| แถวนัดหมายของ Today | เวลาหักเป็น "09:0 / 0" |

เทสต์ทั้งชุดที่ตรวจจอ 320 ตัวอักษร 1.3 เท่า (`ui_regression_test.dart`, `today_page_test.dart`) ผ่านหมด

## สาเหตุที่ยืนยัน

เกณฑ์จัดวางหลายจุดเขียนว่า `width >= MediaQuery.textScalerOf(context).scale(390)` ซึ่งถือว่า `scale()` คูณค่าคงที่ แต่ Android 14 ขึ้นไปขยายตัวอักษรแบบไม่เป็นเส้นตรง (ตัวเล็กขยายมาก ตัวใหญ่ขยายน้อย) `scale(390)` จึงถูกอ่านเป็น "ตัวอักษรขนาด 390" ซึ่งแทบไม่ขยาย เกณฑ์ไม่เคยถูกข้าม ทั้งที่ข้อความขนาด 12–16 บนจอขยายเกือบ 1.3 เท่า

เทสต์จับไม่ได้เพราะ `textScaleFactorTestValue` สร้าง `TextScaler.linear` ซึ่ง `scale(390) = 390 × 1.3` พอดี

ยืนยันจากผล: เปลี่ยนเกณฑ์เป็นอัตราขยายของข้อความขนาดเนื้อหาแล้ว หัวจอ Space กับ Today บนเครื่องเดิมกลับมาครบ และเทสต์ใหม่ที่ใช้ scaler ไม่เป็นเส้นตรงล้มกับโค้ดเดิม

## วิธีแก้

- เพิ่ม `scaledLength(context, length)` ใน `core/widgets/text_width.dart` = `length × scale(14) / 14` ตัวอักษรแบบเส้นตรงได้ค่าเท่าเดิมทุกจุด
- เปลี่ยนทุกจุดที่ใช้ `textScalerOf(context).scale(ความยาว)` เป็น `scaledLength`: `app_shell.dart` (roomy/compact ของหัวจอ), `app_date_field.dart`, `settings_row.dart`, `subscription_card.dart`, `time_view_toggle.dart`, `today_sections.dart`
- ความกว้างที่ต้องพอดีกับข้อความจริง (คอลัมน์เวลาของนัดใน Today) วัดด้วย `singleLineWidth(context, '00:00', style)` แทนการเดา

**กติกา:** ห้ามส่งความยาวที่ไม่ใช่ขนาดตัวอักษรเข้า `TextScaler.scale()`

## แนวทางที่ไม่ได้ใช้

- ซ่อนป้าย Lens ของ Today อย่างเดียว — แก้แค่อาการของ Today ส่วนหัวจอ Space และอีกห้าจุดยังเสียเหมือนเดิม

## ไฟล์ที่เกี่ยวข้อง

- [text_width.dart](../../lib/core/widgets/text_width.dart)
- [text_width_test.dart](../../test/core/widgets/text_width_test.dart) — `NonlinearScaler` รูปเดียวกับ Android
- [today_sections_test.dart](../../test/features/today/presentation/today_sections_test.dart)
- [Space บีบ/ล้นบนจอแคบ](space-narrow-screen-layout.md) — เกณฑ์ 390/320 ของหัวจอมาจากเคสนั้น
- [คำไทยหักกลางคำในช่องแคบ](thai-text-squeezed-beside-controls.md)

## การตรวจยืนยัน

```
.fvm/flutter_sdk/bin/flutter test test/core/widgets/text_width_test.dart test/features/today/presentation/today_sections_test.dart
```

จำลองบน emulator แล้วคืนค่าหลังตรวจ:

```
adb shell settings put system font_scale 1.3
adb shell wm density 640        # 1280px → 320dp
adb shell wm density reset
adb shell settings put system font_scale 1.0
```

ผล 2026-12-04: ถอดการวัด `'00:00'` กลับเป็น `scale(40)` แล้ว `today_sections_test` ล้ม (`Expected: <1> Actual: <2>`) · บน Pixel AVD Android 16 หัวจอ Space แสดง "งานของฉัน" ครบพร้อมปุ่มโปรเจกต์แบบไอคอน และ Today แสดง "4 ธ.ค. 2569" ครบ
