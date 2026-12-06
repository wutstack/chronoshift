# TalkBack อ่าน Slider สองรอบ

วันที่ตรวจ: 2026-12-06 · สถานะ: ยืนยันสาเหตุแล้วว่าอยู่ใน Flutter engine เจ้าของงานเลือกคง Slider ไว้ ไม่แก้ในแอป ตรวจบน Pixel AVD (Android 16) กับ TalkBack 16.0.0 และ Flutter 3.44.0

## อาการ

แตะแถบเฉดสีในแผง "กำหนดเอง" ของฟอร์มโปรเจกต์ แล้ว TalkBack อ่านชื่อกับค่าสองรอบ "เขียว, เฉดสี · เขียว, เฉดสี · Slider" (เจอใน smoke ของ pop-bento ticket 04) แถบความเข้มแบบเลื่อนของรอบก่อนก็เป็นแบบเดียวกัน

widget test ของ semantics มองไม่เห็นอาการนี้ เพราะ semantics tree มี node เดียวที่ถูกต้อง ("เขียว" เป็นค่า "เฉดสี" เป็นชื่อ) การอ่านซ้ำเกิดจากอีเวนต์ที่ฝั่ง Android ส่งให้ TalkBack

## วิธีทำซ้ำ

เปิด TalkBack แล้วแตะ Slider ตัวไหนก็ได้ในแอปหนึ่งครั้ง วิธีแตะจาก adb ให้ TalkBack อ่านโดยไม่กด และวิธีเปิด log ของ TalkBack ดู [ขับ TalkBack ผ่าน adb](driving-talkback-over-adb.md)

```bash
adb logcat -c   # แล้วแตะ Slider ผ่าน adb emu event send
adb logcat -d -v brief | grep 'Speaking fragment text'
```

## หลักฐาน

ใส่ Slider ชั่วคราว 4 แบบไว้ใต้แถบเฉดสีจริง (ไม่ได้ commit) แล้วแตะทีละตัว:

| แบบ | สิ่งที่ TalkBack พูด (อีเวนต์ที่ทำให้พูด) |
| --- | --- |
| แถบเฉดสีของแอป: `MergeSemantics` + `Semantics(label: 'เฉดสี')` + `Slider(semanticFormatterCallback: hueName)` | "เขียว, เฉดสี" (`TYPE_VIEW_SELECTED`) → "เขียว, เฉดสี", "Slider" (`TYPE_VIEW_ACCESSIBILITY_FOCUSED`) → "Swipe up or Swipe down to adjust" |
| `Slider` เปล่า ไม่มีอะไรห่อ | "21%" (`TYPE_VIEW_SELECTED`) → "21%", "Slider" (`TYPE_VIEW_ACCESSIBILITY_FOCUSED`) → "Swipe up or Swipe down to adjust" |
| `Slider(label: 'สาม', semanticFormatterCallback: hueName)` ไม่ห่อ | "เขียว, สาม" สองรอบแบบเดียวกัน |
| `ExcludeSemantics(Slider)` ใต้ `Semantics(label, value, customSemanticsActions)` ไม่มี increase/decrease | "เขียว, สี่" (`TYPE_VIEW_ACCESSIBILITY_FOCUSED`) รอบเดียว → "Actions available, use Tap with 3 fingers to view" ไม่มีคำว่า Slider |

แบบที่ไม่มี increase/decrease แบบเดียวที่อ่านรอบเดียว ทุกแบบที่มีอ่านสองรอบ รวม Slider เปล่า

## สาเหตุ

ยืนยันจาก source ของ engine ใน Flutter 3.44.0 (`engine/src/flutter/shell/platform/android/io/flutter/view/AccessibilityBridge.java` ใน SDK ราวบรรทัด 1400–1415): เมื่อ TalkBack สั่ง `ACTION_ACCESSIBILITY_FOCUS` ที่ node ใดก็ตามที่มี action `INCREASE` หรือ `DECREASE` bridge ส่ง `TYPE_VIEW_ACCESSIBILITY_FOCUSED` แล้วตามด้วย `TYPE_VIEW_SELECTED` ทันที พร้อม comment "SeekBars only announce themselves after this event" TalkBack 16 พูดทั้งสองอีเวนต์ด้วย content description เดียวกัน (`value, label`) จึงได้ยินซ้ำ

`Slider` ของ Material ใส่ `onIncrease` / `onDecrease` ใน `describeSemanticsConfiguration` ทุกครั้งที่ใช้งานได้ (`packages/flutter/lib/src/material/slider.dart`) อาการนี้จึงเกิดกับทุก Slider ของ Flutter บน Android ไม่ใช่วิธีห่อ semantics ของแอป

ข้อสันนิษฐานที่ยังไม่ได้ตรวจ: comment ใน engine บอกว่าเคยต้องส่ง SELECTED เพราะ TalkBack รุ่นเก่าไม่ประกาศ SeekBar ตอนได้โฟกัส (engine PR flutter/engine#27992 เป็นงานในเรื่องเดียวกัน) TalkBack รุ่นปัจจุบันประกาศตอนได้โฟกัสแล้ว อีเวนต์ที่สองจึงกลายเป็นส่วนเกิน ยังไม่ได้หา issue ของ Flutter ที่รายงานอาการนี้ตรง ๆ

## วิธีแก้ / การตัดสินใจ

แก้ในแอปไม่ได้ถ้ายังอยากให้ปรับค่าด้วยท่ามาตรฐานของ Android ทางที่มีคือ:

1. คง Slider ไว้ อ่านซ้ำ แต่ TalkBack บอกว่าเป็น Slider และปัดขึ้น/ลงปรับค่าได้ **← เจ้าของงานเลือกข้อนี้ 2026-12-06**
2. ตัด increase/decrease ออก ใช้ custom action "เฉดถัดไป/เฉดก่อนหน้า" แทน อ่านรอบเดียว แต่ไม่บอกว่าเป็น Slider ปัดขึ้น/ลงไม่ได้ ต้องแตะสามนิ้วเปิดเมนู action
3. ใส่ increase/decrease หลังได้โฟกัส (`onDidGainAccessibilityFocus`) ให้ bridge ไม่เห็น action ตอนส่งอีเวนต์ พึ่งรายละเอียดภายในของ engine ยังไม่ได้ลอง

ไม่ได้แก้โค้ดของแถบเฉดสี (`_HueSlider` ใน `project_color_picker.dart`) `MergeSemantics` + `Semantics(label:)` ยังจำเป็นเพื่อให้ได้ชื่อ "เฉดสี" โดยไม่ใช้ `Slider.label` ที่เป็นข้อความบนป้ายค่าด้วย

ทุกครั้งที่อัปเกรด Flutter ให้ดูซ้ำว่า `AccessibilityBridge.java` ยังส่ง `TYPE_VIEW_SELECTED` ตอนได้โฟกัสไหม:

```bash
grep -n "SeekBars only announce" ~/fvm/versions/<version>/engine/src/flutter/shell/platform/android/io/flutter/view/AccessibilityBridge.java
```

ถ้าไม่เจอแล้ว ให้ทำ smoke ด้วย TalkBack ซ้ำ ถ้าอ่านรอบเดียวแล้วให้อัปเดตเคสนี้

## แนวทางที่ลองแล้วไม่ได้ผล

- เอา `MergeSemantics` + `Semantics(label:)` ออกแล้วใช้ `Slider(label:)` แทน: ยังอ่านซ้ำ (แบบที่ 3 ในตาราง)
- คาดว่าการอ่านซ้ำมาจาก semantics ซ้อนกันสองชั้น: ไม่ใช่ `uiautomator dump` เห็น `android.widget.SeekBar` node เดียว content-desc `เขียว, เฉดสี`

## ไฟล์ที่เกี่ยวข้อง

- `lib/features/space/presentation/widgets/project_color_picker.dart` (`_HueSlider`)
- [04-forms-and-date-picker-android-smoke.md](../done-tickets/pop-bento-tickets/04-forms-and-date-picker-android-smoke.md) ข้อ 10 และข้อสังเกตท้ายผล
- [Screen reader ไม่เห็นปุ่ม](screen-reader-misses-buttons.md) — เรื่อง semantics ซ้อนกันที่ทำให้อ่านผิด ซึ่งไม่ใช่สาเหตุของเคสนี้

## การตรวจยืนยัน

2026-12-06 บน `Pixel_10_Pro` AVD ด้วย build ทดลองจาก `4a32e4a` + Slider 4 แบบชั่วคราว (`flutter build apk --release --split-per-abi --target-platform android-x64`) ผลตามตารางในหัวข้อหลักฐาน หลังตรวจลบโค้ดทดลองออกแล้ว ปิด TalkBack และคืน Log output level เป็น ERROR
