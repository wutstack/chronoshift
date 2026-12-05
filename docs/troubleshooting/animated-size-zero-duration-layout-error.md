# ลดการเคลื่อนไหวแล้ว `AnimatedSize` ล้มตอนขนาดเปลี่ยน

วันที่ตรวจ: 2026-12-05 · สถานะ: แก้ + automated regression · พบระหว่างทำ pop-bento ticket 03 (Space)

## อาการ

เปิด `disableAnimations` แล้วแตะหัวการ์ดโปรเจกต์ใน Space เพื่อยุบ หรือแตะแถบ "เสร็จแล้ว" เพื่อกาง เทสต์ล้มด้วย:

```
A RenderAnimatedSize was mutated in its own performLayout implementation.
A RenderObject must not re-dirty itself while still being laid out.
```

บนเครื่องจริงเป็น assertion ของ debug จึงไม่เห็นใน build release แต่ layout ของเฟรมนั้นถูกสั่งซ้ำกลางทาง

## วิธีทำซ้ำ

`AnimatedSize(duration: Duration.zero, child: ...)` แล้วเปลี่ยน child ให้ขนาดต่างไป เช่น `SizedBox` สูงศูนย์เป็นรายการ จากนั้น `pump()`

## หลักฐาน

stack ชี้ `RenderAnimatedSize._layoutStable` → `_restartAnimation` → `AnimationController.forward` → `notifyListeners` → `markNeedsLayout` ภายใน `performLayout` ของตัวเอง

เทสต์ "ลดการเคลื่อนไหว ยุบและกางการ์ดทันทีโดยไม่ล้ม" ใน `space_page_test.dart`: กับ `MotionSize` ที่ยังใช้ `AnimatedSize` ตอนระยะศูนย์ (รูปเดียวกับโค้ดการ์ดกลุ่มก่อน ticket 03) ล้มด้วยข้อความข้างบน คืน guard แล้วผ่าน

## สาเหตุ (ยืนยันจาก stack)

พอขนาดของลูกเปลี่ยน `RenderAnimatedSize` เริ่มแอนิเมชันใหม่ระหว่าง layout ระยะศูนย์ทำให้ controller จบทันทีในจังหวะนั้นและแจ้ง listener ซึ่งสั่ง `markNeedsLayout` ใส่ตัวเองที่กำลัง layout อยู่ ระยะที่มากกว่าศูนย์ไม่เจอเพราะ controller ยังไม่จบในเฟรมเดียว

การ์ดกลุ่มของ Space ใช้ `AnimatedSize(duration: disableAnimations ? Duration.zero : ...)` มาตั้งแต่ก่อน ticket 03 เทสต์เดิมตรวจแค่ว่า duration เป็นศูนย์ ไม่ได้ยุบจริง จึงไม่เคยเห็น

## วิธีแก้

`MotionSize` ใน `lib/core/widgets/motion_size.dart`: ส่ง token การเคลื่อนไหว (เช่น `motionPage`) เข้าไป ถ้า `context.motion(...)` เป็นศูนย์ให้คืน child ตรง ๆ ไม่ผ่าน `AnimatedSize` แนวเดียวกับ `AnimatedSwitcher` ใน [เคสนั้น](animated-switcher-zero-duration-overlap.md)

ใช้ใน `task_group_card.dart` ทั้งตัวยุบการ์ดและส่วนที่กางของแถบ "เสร็จแล้ว"

## แนวทางที่ลองแล้วไม่ได้ผล

ไม่มี

## ข้อควรรู้

- เปลี่ยนค่าลดการเคลื่อนไหวของเครื่องระหว่างเปิดหน้า โครงวิดเจ็ตใต้ `MotionSize` เปลี่ยน state ข้างในถูกสร้างใหม่ ยอมรับได้เพราะไม่มี state ที่ต้องจำอยู่ใต้นั้น
- `AnimatedSize` ซ้อนกันสองชั้น (ยุบการ์ด + กางแถบ) ชั้นนอกตามชั้นในช้าไปหนึ่งเฟรม เทสต์ที่วัดความสูงต้อง pump ทีละเฟรม (16ms) ไม่ใช่กระโดดทีเดียว

## ไฟล์ที่เกี่ยวข้อง

- [motion_size.dart](../../lib/core/widgets/motion_size.dart)
- [task_group_card.dart](../../lib/features/space/presentation/widgets/task_group_card.dart)
- [space_page_test.dart](../../test/features/space/presentation/space_page_test.dart)

## การตรวจยืนยัน

```
flutter test test/features/space/presentation/space_page_test.dart --plain-name "ยุบและกางการ์ดทันที"
```

ผล 2026-12-05: ผ่าน · ถอด guard ใน `MotionSize` ออกแล้วล้มด้วย `RenderAnimatedSize was mutated in its own performLayout`
