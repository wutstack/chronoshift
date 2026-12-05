# AnimationController แบบ `late final` ถูกสร้างครั้งแรกตอน dispose

วันที่ตรวจ: 2026-12-05 · สถานะ: แก้ + automated regression (pop-bento ticket 02)

## อาการ

เทสต์ของ Today ล้ม 36 ตัวพร้อมกันหลังเพิ่มตัวเลขนับขึ้นใน bento ทุกตัวมี

```
The following assertion was thrown while finalizing the widget tree:
Looking up a deactivated widget's ancestor is unsafe.
...
#4 TickerMode.getValuesNotifier
#5 SingleTickerProviderStateMixin._updateTickerModeNotifier
#7 new AnimationController
#8 _TodayPageState._count
#12 _TodayPageState.dispose
```

## วิธีทำซ้ำ

1. ใน `State` ที่ mix `SingleTickerProviderStateMixin` ประกาศ
   `late final AnimationController _c = AnimationController(vsync: this);`
2. ใช้ `_c` เฉพาะบางเส้นทางของ `build` (เช่น เฉพาะตอนมีข้อมูล) และเรียก
   `_c.dispose()` ใน `dispose()`
3. เปิดหน้าที่ไม่เคยเข้าเส้นทางนั้น แล้วทิ้งต้นไม้วิดเจ็ต (`pumpWidget(SizedBox())` หรือจบเทสต์)

## สาเหตุ (ยืนยันจาก stack)

`late final` สร้างค่าตอนอ่านครั้งแรก หน้าที่ยังไม่มีข้อมูลไม่เคยอ่าน `_count` ใน `build`
ครั้งแรกที่อ่านจึงเป็น `_count.dispose()` ใน `dispose()` ตัวสร้างของ
`AnimationController` เรียก `vsync.createTicker` ซึ่งหา `TickerMode` จาก ancestor
ของ element ที่ถูกถอดแล้ว

## วิธีแก้

สร้าง controller (และ `CurvedAnimation` ที่ห่อมัน) ใน `initState` แทน `late final`
ที่มีตัวสร้าง ดู `_TodayPageState.initState` ใน
`lib/features/today/presentation/pages/today_page.dart`

controller ที่ถูกอ่านใน `build` ทุกครั้งแน่นอน (เช่น `_enter` ของ `AppShell`, `_pop` ของ
`TaskDoneBox`) ไม่เจอปัญหานี้ แต่ถ้าวันหนึ่งย้ายไปอ่านแบบมีเงื่อนไขจะเจอทันที

## แนวทางที่ลองแล้วไม่ได้ผล

ไม่มี

## ไฟล์ที่เกี่ยวข้อง

- `lib/features/today/presentation/pages/today_page.dart`
- `test/features/today/presentation/today_page_test.dart` (ทุกเทสต์ที่ทิ้งแอปตอนจบ และ
  "ยังไม่มีอะไรเลย ขึ้นหน้าว่างที่เพิ่มงานของวันนี้ได้" ที่ไม่เคยมี bento)

## การตรวจยืนยัน

```
flutter test test/features/today
```

ก่อนแก้: `+44 -36` ทุกตัวที่ล้มมี assertion ข้างบน · หลังแก้: ผ่านทั้งหมด
