# Space บีบ/ล้นบนจอแคบ และชื่อโปรเจกต์ยาว

วันที่ตรวจ: 2026-11-06 · สถานะ: แก้และมี regression test แล้ว ตรวจด้วยภาพจากฟอนต์จริง แต่ยังไม่ได้ลองบนเครื่องจริง

## อาการ

| จุด | อาการ | ค่าที่วัดได้ก่อนแก้ |
| --- | --- | --- |
| `ProjectPicker` | ชื่อยาวล้นชิป | `RenderFlex overflowed by 1151 pixels` ที่กว้าง 320 |
| `ProjectTabs` | แท็บเดียวกินทั้งแถบ | ข้อความกว้าง 1428px |
| `ProjectTabs` | เป้าแตะเตี้ยกว่ากติกา | สูง 36px จากที่ต้องได้ 48px |
| `TaskCard` | ล้นเมื่อมีหมายเหตุ | `overflowed by 237 pixels` ที่กว้าง 320 ตัวอักษร 1.3 เท่า |
| หัวจอ Space | ชื่อหน้าถูกตัดเป็น "งานข…" ที่ 360 และเกือบหายที่ 320 ตัวอักษร 1.3 เท่า | จากภาพที่เรนเดอร์ |
| `AppDateField` | ปี พ.ศ. ถูกตัดเป็น "6 พ.ย.…" ในฟอร์มที่กว้าง 360 | จากภาพที่เรนเดอร์ |
| แท็บ/ตัวเลือกกล่องเข้า | ตอนถูกเลือกอ่านยากกว่าตอนไม่เลือก | จากภาพที่เรนเดอร์ |

ตัวเลข overflow วัดในเทสต์ซึ่งใช้ฟอนต์ทดสอบที่กว้างกว่าจริง ขนาดบนเครื่องจริงจะน้อยกว่านี้ แต่กติกาการจัดวางที่เสียเป็นตัวเดียวกัน

## สาเหตุที่ยืนยัน

- `Text` อยู่ใน `Row` โดยไม่มี `Flexible` จึงไม่รู้ขอบเขตความกว้าง
- `ListView` แนวนอนมี padding แนวตั้ง 12 ในกล่องสูง 48 ความสูงจึงเหลือ 36 และ `MinTapTarget` ขยายเกินข้อจำกัดของ parent ไม่ได้
- `TaskCard` วางชิปกับหมายเหตุเรียงกันในแถวเดียว ขณะที่ต้นแบบ `space.jsx` วางซ้อนกันในแนวตั้ง
- ต้นแบบกว้าง 390 แต่หัวจอ Space มีปุ่มโปรเจกต์กับป้าย Lens ที่ไม่ยอมหด ชื่อหน้าจึงเป็นตัวเดียวที่ถูกบีบเมื่อจอแคบกว่านั้น
- `AppDateField` มีไอคอนปฏิทิน 25px คู่กับปุ่มล้าง 48px ในช่องที่กว้างแค่ 156px
- `inboxColor` ไม่มี `deep` จึงใช้สีเทาหลักเป็นตัวอักษรบนพื้นอ่อนของตัวเอง

## วิธีแก้

- ใส่ `Flexible` + ellipsis ให้ชื่อใน picker, แท็บ และป้ายหมายเหตุ และจำกัดแท็บกว้างสุด 220px
- เอา padding แนวตั้งของแถบแท็บออก ความสูงรวมยังเป็น 48 เท่าเดิม
  - **2026-12-05 (pop-bento ticket 03):** แถบกรองเลิกตรึงความสูง 48 สูงตามชิปแทน ชิปแต่ละอันยังมีเป้าแตะอย่างน้อย 48 จาก `MinTapTarget` ตัวอักษรใหญ่แล้วแถบสูงตามโดยไม่ล้น
- `TaskCard` ซ้อนชิปกับหมายเหตุตามต้นแบบ และจำกัดคอลัมน์ขวาที่ 40% ของจอ ชิปที่ยาวเกินจะขึ้นบรรทัดใหม่
- หัวจอซ่อนป้าย Lens เฉพาะบน Space เมื่อจอแคบกว่า 390 คูณ text scale เพราะป้ายซ้ำกับแถบล่างอยู่แล้ว Lens อื่นไม่ได้รับผลกระทบ
  - **2026-12-04:** บนเครื่องจริง Android 16 เกณฑ์นี้ไม่เคยทำงาน เพราะเขียนเป็น `TextScaler.scale(390)` ซึ่งใช้ไม่ได้กับตัวอักษรขยายแบบไม่เป็นเส้นตรง ชื่อหน้า Space จึงยังถูกตัดเป็น "งานของ…" แก้แล้วด้วย `scaledLength` ดู [nonlinear-font-scale-layout-thresholds.md](nonlinear-font-scale-layout-thresholds.md)
- `AppDateField` เมื่อมีปุ่มล้าง จะเอาไอคอนปฏิทินและ padding ขวาออก
- เพิ่ม `deep` ให้ `inboxColor`

ไม่มีแนวทางที่ลองแล้วล้มเหลว

## ไฟล์ที่เกี่ยวข้อง

- [project_picker.dart](../../lib/features/space/presentation/widgets/project_picker.dart)
- [project_tabs.dart](../../lib/features/space/presentation/widgets/project_tabs.dart)
- [task_card.dart](../../lib/features/space/presentation/widgets/task_card.dart)
- [app_shell.dart](../../lib/features/shell/app_shell.dart)
- [app_date_field.dart](../../lib/core/widgets/app_date_field.dart)
- [app_palette.dart](../../lib/core/theme/app_palette.dart)

## การตรวจยืนยัน

```powershell
fvm flutter test test/features/space/presentation/project_widgets_test.dart
fvm flutter test test/accessibility_polish_test.dart --plain-name "การ์ดงานมีหมายเหตุ"
fvm flutter test test/accessibility_polish_test.dart --plain-name "AppDateField สองช่อง"
fvm flutter test test/features/space --plain-name "จอแคบกว่าต้นแบบ"
```

ผลรอบที่แก้: full suite **626 ผ่าน, 2 ข้าม** เป็นผลของ working tree ณ รอบนั้น

ภาพตรวจด้วยตาสร้างจาก widget test ชั่วคราวที่โหลดฟอนต์ Anuphan และ MaterialIcons แล้ว `RepaintBoundary.toImage` ที่ 320, 360 และ 390 ไฟล์เทสต์ถูกลบทิ้งแล้วเพราะไม่ใช่ golden ของโปรเจกต์ ถ้าเจออาการคล้ายกันให้ใช้วิธีเดียวกัน เพราะฟอนต์ทดสอบปกติแสดงภาษาไทยเป็นสี่เหลี่ยมและกว้างกว่าจริง

ยังไม่ยืนยัน: ผลบนเครื่องจริง และธีมมืดของหน้าจอเหล่านี้ เพราะภาพที่ตรวจเป็นธีมสว่างทั้งหมด
