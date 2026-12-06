# ป้ายเล็กยืดเป็นแถบเต็มบรรทัดเพราะ `Container` มี `alignment`

วันที่ตรวจ: 2026-12-06 · สถานะ: แก้ + automated regression (pop-bento ticket 06)

## อาการ

ป้ายนับ "3" ข้างหัวหมวด "นัดหมาย" ในมุมมองนัดหมายของ Time ยืดเป็นแถบสี Time ยาวเต็มความกว้างและตกลงไปอยู่บรรทัดของตัวเองใต้ชื่อหมวด เทสต์ทุกตัวผ่าน เห็นครั้งแรกในภาพหน้าจอตอน Android smoke

## วิธีทำซ้ำ

วาง `Container(alignment: Alignment.center, constraints: BoxConstraints(minWidth: 24), child: Text('3'))` เป็นลูกของ `Wrap` ที่อยู่ในพื้นที่กว้าง

## หลักฐาน

ภาพหน้าจอจาก APK release บน Pixel AVD ป้ายกว้างเท่าทั้งแถว ส่วน `uiautomator dump` ไม่ช่วยเพราะป้ายอยู่ใต้ `excludeSemantics`

## สาเหตุที่ยืนยัน

`Container` ที่มี `alignment` ห่อลูกด้วย `Align` ซึ่งขยายเต็มขนาดที่พ่อแม่อนุญาตเมื่อข้อจำกัดมีขอบ `Wrap` ให้ลูกกว้างได้ถึงความกว้างของ `Wrap` ป้ายจึงกว้างเต็มบรรทัด และเพราะกว้างเต็มบรรทัดจึงวางต่อจากชื่อหมวดไม่ได้ ต้องขึ้นบรรทัดใหม่

ยืนยันด้วยการใส่ `alignment` กลับแล้วเทสต์ใหม่ล้ม

## วิธีแก้

เอา `alignment` ออก ใช้ `TextAlign.center` กับข้อความแทน `Container` จึงกว้างเท่าข้อความ (ขั้นต่ำ 24 ตาม `constraints`)

ถ้าต้องจัดกลางลูกที่เล็กกว่าขั้นต่ำจริง ๆ ใช้ `Center(widthFactor: 1, heightFactor: 1)` ซึ่งไม่ขยายเกินลูก

## แนวทางที่ลองแล้วไม่ได้ผล

ไม่มี

## ไฟล์ที่เกี่ยวข้อง

- [day_view.dart](../../lib/features/time/presentation/widgets/day_view.dart) `_SectionTitle`
- [day_view_test.dart](../../test/features/time/presentation/day_view_test.dart)

## การตรวจยืนยัน

```
flutter test test/features/time/presentation/day_view_test.dart --plain-name "ป้ายนับอยู่ข้างชื่อหมวด"
```

ผล 2026-12-06: ผ่าน ใส่ `alignment: Alignment.center` กลับแล้วล้ม build ใหม่แล้วป้ายเป็นวงเล็กข้าง "นัดหมาย" บน AVD
