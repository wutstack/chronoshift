# เปลี่ยนหน้า กล่องยืนยัน และแถบแจ้งผลยังเคลื่อนไหวทั้งที่ลดการเคลื่อนไหว

- **วันที่:** 2026-12-06
- **สถานะ:** แก้ + automated regression (pop-bento ticket 12)
- **ที่เจอ:** ตอนตรวจการเคลื่อนไหวทั้งแอปของ ticket 12

## อาการ

ตั้ง "ลบภาพเคลื่อนไหว" ของเครื่องแล้ว การเคลื่อนไหวที่แอปเขียนเองหยุดหมด แต่ยังมีสามจุดที่เคลื่อนไหวตามค่าตั้งต้นของ Material:

- เปลี่ยนหน้าจาก splash เข้า Today (ซูม/จางของ `MaterialPageRoute` ราว 300ms)
- กล่องยืนยันลบและกล่อง "ออกจากระบบ?" (`showDialog` 150ms)
- แถบแจ้งผลลอยเหนือแถบล่าง (`SnackBar` 250ms)

## วิธีทำซ้ำ

widget test ที่ตั้ง `FakeAccessibilityFeatures(disableAnimations: true)` เปิดแอป แล้ววาดเฟรมด้วย `pump(Duration.zero)` จนเจอ `TodayPage` (ไม่ให้เวลาเดิน) แล้วพิมพ์สถานะ

```
SPLASH-STILL=1 RUNNING=true
```

คือ Today ขึ้นแล้ว แต่ splash ยังอยู่ใต้มันและมีอนิเมชันวิ่งอยู่ — หน้าใหม่กำลังเลื่อนเข้าแบบปกติ

## สาเหตุที่ยืนยันแล้ว

Flutter 3.44 ไม่ดู `MediaQuery.disableAnimations` ในสามที่นี้ ระยะเวลามาจากค่าคงที่ของ route หรือ `ScaffoldMessenger` เอง (อ่าน `packages/flutter/lib/src/material/scaffold.dart` `showSnackBar` สร้าง controller จาก `snackBarAnimationStyle?.duration` หรือค่าตั้งต้น) ตัวช่วย `context.motion` ของแอปไม่เคยถูกเรียกในเส้นทางพวกนี้

## วิธีแก้

- `lib/core/router/app_router.dart` — `/splash` และ shell ใช้ `CustomTransitionPage` ที่จางเข้าและขยับขึ้นด้วย `RiseIn` ตาม `motionPage` / `curvePage` ระยะมาจาก `context.motion(motionPage)` ลดแล้วเป็นศูนย์ จึงเปลี่ยนหน้าทันที
- `lib/core/widgets/app_sheet.dart` `modalAnimation(context)` — `AnimationStyle` ตาม `motionSheet` / `curveSheet` ตัวเดียวสำหรับทุกอย่างที่ลอยทับจอ: `showAppSheet` (`sheetAnimationStyle`), `confirmSheetDelete` และ `_confirmSignOut` (`showDialog(animationStyle:)`), `showAppMessage` (`showSnackBar(snackBarAnimationStyle:)`)

## ข้อควรรู้ตอนเขียนเทสต์

- แถบแจ้งผลอ่านการลดการเคลื่อนไหวจาก context ของ `ScaffoldMessenger` ซึ่งอยู่ใน `MaterialApp` เหนือ `home` เทสต์ที่ห่อ `MediaQuery(disableAnimations: true)` ไว้ใต้ `home` จะเห็นแถบยังเลื่อนอยู่ ทั้งที่บนเครื่องจริงปิดได้ ให้ตั้งที่ระดับเครื่องด้วย `tester.platformDispatcher.accessibilityFeaturesTestValue`
- หลัง `tester.tap` ระลอกของ `InkWell` ยังวิ่งอยู่ `tester.hasRunningAnimations` จึงเป็นจริงแม้การเคลื่อนไหวที่ตรวจจะจบแล้ว ให้ตรวจค่าของตัวมันเอง เช่น `ModalRoute.of(...).animation.value` หรือ `SnackBar.animation.value`
- `tester.pump()` ที่ไม่ส่งระยะไม่ทำให้เวลาของเทสต์เดิน ตัวจับเวลาหน่วงศูนย์ (`Timer(Duration.zero, …)` ของ splash ตอนลดการเคลื่อนไหว) จึงไม่ทำงาน ใช้ `pump(Duration.zero)`

## แนวทางที่ไม่ใช้

- `ThemeData.pageTransitionsTheme` — ตัวสร้าง transition ไม่รู้ `MediaQuery` ตอนกำหนดระยะ ทำได้แค่ซ่อนภาพ อนิเมชันของ route ยังวิ่งและหน้าเดิมค้างอยู่ใต้จนครบเวลา
- `NoTransitionPage` ทุกครั้ง — จอแรกหลัง splash จะโผล่ทันทีหลังจางเป็นพื้นเปล่า ทั้งที่ผู้ใช้ไม่ได้ลดการเคลื่อนไหว

## ไฟล์ที่เกี่ยวข้อง

- `lib/core/router/app_router.dart`
- `lib/core/widgets/app_sheet.dart`
- `lib/features/auth/presentation/widgets/account_card.dart` (`SignOutButton` เดิมอยู่ใน `auth_settings_section.dart` ซึ่งถูกลบใน notification ticket 03)
- `test/app_test.dart` กลุ่ม "การเปิดแอป"
- `test/core/widgets/modal_animation_test.dart`

## ตรวจซ้ำ

```
fvm flutter test test/app_test.dart --plain-name "splash ไม่เต้นและไม่จาง"
fvm flutter test test/core/widgets/modal_animation_test.dart
```

ผล 2026-12-06: ผ่านทั้งคู่ · แก้ `_enterPage` ให้ใช้ `motionPage` ตรง ๆ แล้วเทสต์ splash แดง · แก้ `modalAnimation` ให้ใช้ `motionSheet` ตรง ๆ แล้วเทสต์ลดการเคลื่อนไหวของกล่องยืนยันและแถบแจ้งผลแดง
