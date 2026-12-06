# MinTapTarget รับแตะได้แค่บนตัววาด

วันที่ตรวจ: 2026-11-06 · สถานะ: แก้ที่ widget ร่วมและมี regression test แล้ว ยังไม่ได้ลองบนเครื่องจริง

## อาการ

- แตะพลาดข้างช่องติ๊กงานนิดเดียว ฟอร์มแก้ไขเปิดขึ้นมาแทนการติ๊ก
- ไอคอนดินสอแก้โปรเจกต์ กดติดยาก เพราะพื้นที่รับแตะเหลือเท่าตัวไอคอน 18px

## วิธีทำซ้ำ

แตะภายในกรอบ 48×48 ของ `MinTapTarget` แต่นอกตัววาด เช่น มุมของช่องติ๊กที่วาดกว้าง 23px

## หลักฐาน

รัน regression test ก่อนแก้ แตะที่ `topLeft + (4, 4)` ของเป้าแตะ:

```
touch target และ semantics แตะพลาดข้างช่องติ๊กนิดเดียว ต้องติ๊ก ไม่ใช่เปิดฟอร์ม
Expected: <1>, Actual: <0>
```

## สาเหตุที่ยืนยัน

`GestureDetector` ปริยายเป็น `HitTestBehavior.deferToChild` และ `Align` ใน `MinTapTarget` ไม่รับ hit บนพื้นที่ว่างรอบ child การแตะส่วนนั้นจึงทะลุไปถึง `GestureDetector` ของการ์ดข้างหลัง

เทสต์เดิมวัดแค่ขนาดของ widget และ semantics ซึ่งได้ 48px ถูกต้อง จึงจับพื้นที่ที่แตะไม่ติดไม่ได้ ส่วน call site บางจุดเขียน `behavior: HitTestBehavior.opaque` เองอยู่แล้ว (`app_shell.dart`, `time_view_toggle.dart`) จุดเหล่านั้นจึงไม่เจออาการนี้

## วิธีแก้

ครอบ `MinTapTarget` ด้วย `Listener(behavior: HitTestBehavior.opaque)` จุดเดียว ทุกจุดที่ใช้ widget นี้ได้เป้าแตะเต็ม 48px จริงตามที่ doc comment ระบุ รวมถึงจุดใน Time และ Sub โดยไม่ต้องแก้ทีละที่

ไม่ได้ลบ `behavior: HitTestBehavior.opaque` ที่ call site เดิม เพราะไม่กระทบผลและอยู่นอกขอบเขตงาน

ทางเลือกที่พิจารณาแต่ไม่ได้ลองรัน: เติม `opaque` ทีละ call site ซึ่งเสี่ยงลืมเมื่อเพิ่มปุ่มใหม่ และไม่ได้ใช้ `ColoredBox` สีโปร่งใสเพราะโปรเจกต์ไม่ให้ระบุสีใน widget

## ภาคต่อ 2026-12-05: ขอบที่หนาขึ้นกินเป้าแตะของปุ่มในช่อง

pop-bento ticket 04 เปลี่ยนขอบช่องกรอกเป็น 1.5 แล้วเทสต์ "AppDateField สูงเท่ากันก่อนและหลังมีวันที่" ใน `accessibility_polish_test.dart` ล้ม ปุ่มล้างวันที่สูงเหลือ 47 สาเหตุ: `Container(height: 50, decoration: BoxDecoration(border: …))` นับความหนาของขอบเป็น padding ข้างใน `MinTapTarget` จึงได้พื้นที่ไม่ถึง 48 แก้โดยวาดขอบด้วย `foregroundDecoration` ซึ่งทับด้านบนไม่กินที่ข้างใน ช่องวันเริ่ม/วันจบของตัวเลือกวันที่ใหม่ให้ปุ่มล้างกว้าง 48 แทนระยะขอบขวาด้วยเหตุผลเดียวกัน

## ภาคต่อ 2026-12-07: ช่องหดตามเนื้อเพราะ Align ปล่อยความกว้าง

notification ticket 03 ตัวเลือกธีมสามช่องในหน้าตั้งค่า (`settings_page.dart` `_ThemeOption`) วางใน `Expanded` แต่บน Pixel AVD ช่อง "ตามระบบ" กว้างกว่า "สว่าง" และ "มืด" ทุกช่องหดเท่าชื่อของตัวเอง ทั้งที่ semantics ของแต่ละช่องยังกว้างหนึ่งในสามเท่ากัน (`uiautomator dump`) เทสต์ตอนนั้นไม่ได้วัดความกว้าง

สาเหตุที่ยืนยัน: `MinTapTarget` ห่อลูกด้วย `Align(widthFactor: 1, heightFactor: 1)` ซึ่งส่งข้อจำกัดแบบหลวมให้ลูก `Container` ที่ข้างในเป็น `Column` (ไอคอนบนชื่อ) จึงกว้างเท่าเนื้อ แบบเดิมของแผงตั้งค่าไม่เจอเพราะข้างในเป็น `Row` ซึ่งยืดเต็มแนวนอนเอง

แก้: ให้ `Container` ของช่องขอ `width: double.infinity` เอง ไม่ได้แก้ `MinTapTarget` เพราะปุ่มเล็กอื่นทั้งแอปพึ่งการจัดกลางของมัน Regression: `settings_page_test.dart` "สามช่องกว้างเท่ากันเต็มแถว ไม่หดตามความยาวชื่อ" ก่อนแก้แดง (50.4 กับ 76.1) หลังแก้ผ่าน ตรวจบน AVD build ใหม่แล้วสามช่องเท่ากัน

## ไฟล์ที่เกี่ยวข้อง

- [min_tap_target.dart](../../lib/core/widgets/min_tap_target.dart)
- [settings_page.dart](../../lib/features/settings/presentation/pages/settings_page.dart)
- [app_date_field.dart](../../lib/core/widgets/app_date_field.dart)
- [task_card.dart](../../lib/features/space/presentation/widgets/task_card.dart)
- [accessibility_polish_test.dart](../../test/accessibility_polish_test.dart)

## การตรวจยืนยัน

```powershell
fvm flutter test test/accessibility_polish_test.dart --plain-name "MinTapTarget รับแตะได้เต็มพื้นที่"
fvm flutter test test/accessibility_polish_test.dart --plain-name "แตะพลาดข้างช่องติ๊ก"
```

ผลรอบที่แก้: full suite **626 ผ่าน, 2 ข้าม** รวมเทสต์ของ Time และ Sub ที่ใช้ widget นี้ เป็นผลของ working tree ณ รอบนั้น

ยังไม่ยืนยัน: ความรู้สึกตอนแตะบนเครื่องจริง และปุ่มที่อยู่ชิดกันใน Time/Sub ว่าเป้าแตะที่กว้างขึ้นเกยกันหรือไม่ เทสต์ไม่ได้ครอบคลุมจุดนี้
