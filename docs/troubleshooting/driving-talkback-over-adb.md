# ขับ TalkBack ผ่าน adb แล้วกดปุ่มจริงแทนการอ่าน

วันที่ตรวจ: 2026-12-04 · สถานะ: ยืนยันอาการและมีวิธีที่ใช้ได้ ตรวจบน Pixel AVD (Android 16, Google Play image) กับ TalkBack 16

## อาการ

- เปิด TalkBack แล้วใช้ `adb shell input tap` เพื่อให้อ่านปุ่ม ปุ่มกลับถูกกดจริง เช่น แตะ "ส่งออกข้อมูล" แล้วหน้าเลือกไฟล์เปิดขึ้นมา ถ้าแตะปุ่มลบในขั้นตอนลบบัญชี บัญชีจะถูกลบจริง
- แตะข้อความที่ไม่ใช่ปุ่มด้วย `input tap` แล้ว TalkBack ไม่พูดอะไร
- เปิด "Single-tap to activate" ของ TalkBack แล้ว `input tap` ก็ยังกดเลย

## สาเหตุ

ยืนยันจากผลข้างบน: event จาก `adb shell input` ถูกส่งเข้าแอปตรง ๆ ไม่ผ่าน touch exploration ของ TalkBack จึงเป็นการกดเสมอ

## วิธีที่ใช้ได้

แตะผ่าน console ของ emulator ซึ่งส่ง touch เข้าทาง hardware เสมือน TalkBack จึงตีความเป็นการเลือกและอ่าน แตะครั้งเดียวไม่กดอะไร:

```bash
x=$(( X_PIXEL * 32767 / SCREEN_WIDTH )); y=$(( Y_PIXEL * 32767 / SCREEN_HEIGHT ))
adb emu event send EV_ABS:ABS_MT_SLOT:0 EV_ABS:ABS_MT_TRACKING_ID:7 \
  EV_ABS:ABS_MT_POSITION_X:$x EV_ABS:ABS_MT_POSITION_Y:$y EV_ABS:ABS_MT_PRESSURE:50 EV_SYN:0:0
adb emu event send EV_ABS:ABS_MT_TRACKING_ID:-1 EV_SYN:0:0
```

- พิกัดต้องแปลงเป็นช่วง 0–32767 ของ `virtio_input_multi_touch` ดูได้จาก `adb shell getevent -lp`
- ใช้ `EV_SYN:0:0` เพราะ console ไม่รู้จักชื่อ `SYN_REPORT`
- เว้นระยะระหว่างการแตะอย่างน้อยหนึ่งวินาที ไม่งั้นอาจกลายเป็น double tap ซึ่งคือการกด

อ่านสิ่งที่ TalkBack พูดจาก log: เปิด TalkBack settings → Advanced settings → Developer settings → Log output level เป็น VERBOSE แล้ว

```bash
adb logcat -d -v brief | grep 'Speaking fragment text'
```

เปลี่ยนหน้าระหว่างทดสอบ ให้ปิด TalkBack ก่อน แล้วค่อยใช้ `input tap`:

```bash
adb shell settings delete secure enabled_accessibility_services
adb shell settings put secure accessibility_enabled 0
```

เปิดกลับด้วย `settings put secure enabled_accessibility_services com.google.android.marvin.talkback/com.google.android.marvin.talkback.TalkBackService` และ `accessibility_enabled 1`

## ข้อสังเกตเพิ่ม (2026-12-05, Pixel_10_Pro AVD, TalkBack 16.0.0)

- เปิด TalkBack ด้วย `settings put` แล้วกล่อง "Allow Android Accessibility Suite to send you notifications?" ขึ้นบังแอปทุกครั้ง ขณะ TalkBack เปิด `input tap` ปิดกล่องนี้ไม่ได้ และแตะสองครั้งผ่าน console ช้าเกินจนไม่นับเป็น double tap ที่ใช้ได้คือ `input keyevent KEYCODE_BACK` ซ้ำจน `dumpsys window | grep mCurrentFocus` ไม่ใช่ `GrantPermissionsActivity` แล้ว (ค้างอยู่หลายกล่อง)
- กันไม่ให้ถามซ้ำ: `pm revoke ... POST_NOTIFICATIONS` แล้ว `pm set-permission-flags com.google.android.marvin.talkback android.permission.POST_NOTIFICATIONS user-fixed` เป็นคำสั่งแยก รอบนี้ส่ง `user-set user-fixed` ในคำสั่งเดียวแล้วได้แค่ `USER_SET` กล่องจึงยังขึ้น ตรวจด้วย `dumpsys package com.google.android.marvin.talkback | grep "POST_NOTIFICATIONS: granted"` ต้องเห็น `USER_FIXED`
- เลือก Log output level เป็น VERBOSE แล้วมีกล่อง "Enable verbose logging?" ต้องกด "Yes, enable verbose logging" ไม่งั้นค่ายังเป็น ERROR และ log มีแค่ `requestAudioFocus` ไม่มี `Speaking fragment text`
- แตะโหนดที่ TalkBack focus อยู่แล้วซ้ำ จะได้ยินแค่ "Double-tap to activate" ให้แตะที่อื่นก่อนแล้วค่อยแตะกลับมา และรอราว 5 วินาทีก่อนอ่าน log คำว่า "Button" กับคำแนะนำมาทีหลังชื่อ
- ใน Git Bash ต้อง `export MSYS_NO_PATHCONV=1` ก่อน `adb shell uiautomator dump /sdcard/ui.xml` ไม่งั้น `/sdcard` ถูกแปลงเป็น path ของ Windows
- Flutter ส่ง `hint` รวมเข้าไปใน content-desc เช่น `เพิ่ม, เปิดตัวเลือก` จึงตรวจจาก `uiautomator dump` ได้ก่อนเปิด TalkBack

## แนวทางที่ลองแล้วไม่ได้ผล

- `adb shell input keycombination KEYCODE_ALT_LEFT KEYCODE_DPAD_RIGHT` (คีย์ลัดไปรายการถัดไปของ TalkBack) ไม่มีผล
- `adb shell sendevent /dev/input/event2 ...` ได้ `Permission denied` เพราะ Google Play image ไม่มี root
- "Single-tap to activate" ไม่ได้ทำให้ `input tap` กลายเป็นการอ่าน
- บน LDPlayer ปิด Wi-Fi แล้ว adb หลุด ดู [เปิดแอปออฟไลน์แล้วซิงก์ล้ม](offline-startup-sync-failure.md)

## หลังทดสอบ

คืนค่าที่แก้ไว้: Log output level เป็น ERROR, ปิด Display speech output, ปิด TalkBack และถ้าตั้ง flag สิทธิ์แจ้งเตือนของ Accessibility Suite ไว้ ให้ล้างด้วย `pm clear-permission-flags com.google.android.marvin.talkback android.permission.POST_NOTIFICATIONS user-set user-fixed`

## ไฟล์ที่เกี่ยวข้อง

- [TalkBack ไม่ประกาศหัวข้อเป็น Heading](talkback-heading-not-announced.md)
- [09-delete-account-android-smoke.md](../done-tickets/syncrls-tickets/09-delete-account-android-smoke.md)

## การตรวจยืนยัน

2026-12-04 แตะผ่าน console ที่ปุ่ม "ลบบัญชีถาวร" ขณะติ๊กช่องยืนยันแล้ว TalkBack อ่าน `ลบบัญชีถาวร|Button|Double-tap to activate` และบัญชีไม่ถูกลบ
