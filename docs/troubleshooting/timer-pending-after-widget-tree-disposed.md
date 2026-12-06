# ตัวจับเวลาของ cubit ระดับ shell ค้างหลังต้นไม้วิดเจ็ตถูกทิ้ง

วันที่ตรวจ: 2026-12-04 · สถานะ: แก้ + automated regression (today-tickets/02) · Flutter 3.44.0, Windows 11

## อาการ

เพิ่ม `TodayCubit` ที่ตั้ง `Timer` ไว้อ่านนาฬิกาใหม่ทุกต้นนาที แล้ว widget test ที่ pump `ChronoShiftApp` ทั้งตัวล้ม 54 เทสต์ ทั้งที่ assertion ของเทสต์เองผ่าน:

```
A Timer is still pending even after the widget tree was disposed.
'package:flutter_test/src/binding.dart': Failed assertion: line … pos …: '!timersPending'
```

เทสต์ที่ล้มกระจายทุกไฟล์ที่เปิดแอปเต็ม (`app_test`, `task_widgets_test`, `time_widgets_test`, `sub_widgets_test` …) ไม่เกี่ยวกับสิ่งที่เทสต์ตรวจ

## วิธีทำซ้ำ

ให้ cubit ที่ลงทะเบียนเป็น lazy singleton ใน `injection.dart` (มี `dispose: close`) ตั้ง `Timer` ใน `start()` ซึ่ง `app.dart` เรียกตอนสร้างแอป แล้วรันเทสต์ใดก็ได้ที่ใช้ `appTestWidgets` + `ChronoShiftApp`

## สาเหตุที่ยืนยัน

flutter_test ตรวจตัวจับเวลาที่ค้างทันทีหลังทิ้งต้นไม้วิดเจ็ตตอนจบเทสต์ ซึ่งเกิด **ก่อน** `addTearDown` ของ `appTestWidgets` ที่เรียก `getIt.reset()` เพื่อปิด cubit ระดับ shell ตัวจับเวลาที่ผูกกับอายุของ cubit จึงยังไม่ถูกยกเลิกตอนถูกตรวจ

ยืนยันจากการรันเทียบ: รอบแรก 105 ล้ม (54 เป็นข้อความนี้) หลังย้ายการเริ่ม/หยุดตัวจับเวลาไปผูกกับหน้าจอ ข้อความนี้หายหมด และเทสต์ที่เหลือที่ล้มเป็นเรื่องอื่น (แอปเปิดมาที่ Today แทน Space)

## วิธีแก้

ตัวจับเวลาต้องตายพร้อม **หน้าจอ** ไม่ใช่พร้อม cubit ระดับ shell:

- `TodayCubit.start()` ฟังสตรีมอย่างเดียว ไม่ตั้งตัวจับเวลา
- `TodayCubit.startTicking()` / `stopTicking()` แยกออกมา `TodayPage` เรียกใน `initState` / `dispose`
- กติกาว่าจะยิงเมื่อไหร่ (ต้นนาทีถัดไปของนาฬิกาที่ฉีดเข้ามา) ยังอยู่ใน cubit เทสต์ได้ด้วย unit test ธรรมดา

## แนวทางที่ไม่ได้ใช้

- ยกเลิกตัวจับเวลาใน `addTearDown` ของแต่ละเทสต์ — ต้องแก้ทุกเทสต์ที่มีอยู่และเทสต์ใหม่ทุกตัวต้องจำเอง
- เลี่ยงด้วย `Stream.periodic` — ข้างในก็เป็น `Timer` เหมือนกัน

## อาการใกล้เคียง: รอค่าตั้งที่บันทึกลงเครื่องแล้วเทสต์ค้าง

`await getIt<SubVisibilityCubit>().setHidden(hidden: true)` ใน widget test ค้างจนชนเวลาของคำสั่งข้างนอก (`--timeout 60s` ไม่ช่วย) และพาเทสต์ที่เหลือในไฟล์ค้างไปด้วย

ยืนยันแล้ว: เปลี่ยนเป็น `unawaited(...)` แล้วเทสต์จบ เพราะ `setHidden` `emit` ก่อนบันทึก สถานะที่หน้าจอต้องใช้จึงเปลี่ยนแล้ว
ข้อสันนิษฐาน (ยังไม่ได้ไล่): การบันทึกผ่าน `shared_preferences` ใน widget test ที่ไม่ได้ `setMockInitialValues` ไม่มีวันจบในโซนเวลาปลอม

### ภาคต่อ (2026-12-05): `MissingPluginException` โผล่หลังเทสต์จบ

อาการ: เทสต์ "ซ่อน Sub แล้วไม่มีตัวเลือกบริการ" ของ today-tickets/03 เรียก `_hideSub()` ก่อน `pumpWidget` แล้วล้มเฉพาะตอนรันทั้งไฟล์ `today_page_test.dart` รันเดี่ยวด้วย `--plain-name` ผ่าน:

```
MissingPluginException(No implementation found for method getAll on channel
plugins.flutter.io/shared_preferences)  (but after the test had completed)
SettingsRepositoryImpl.saveHideSub ← SubVisibilityCubit.setHidden ← _hideSub
```

ยืนยันแล้ว: ไฟล์นี้ไม่ได้ตั้ง `SharedPreferences.setMockInitialValues` การบันทึกจึงวิ่งไปหา platform channel จริง ซึ่งไม่มีในเทสต์ ใส่ `SharedPreferences.setMockInitialValues({})` ใน `setUp` แล้วผ่านทั้งไฟล์ (30 เทสต์ รันสองรอบ) ไฟล์เทสต์แอปเต็มตัวอื่นอย่าง `delete_account_app_test.dart` ตั้งไว้แบบนี้อยู่แล้ว

ข้อสันนิษฐาน: error จะโผล่ในเทสต์ไหนขึ้นกับว่าคำตอบของ channel ถูกประมวลผลระหว่างเทสต์ไหน เทสต์ซ่อน Sub เดิมเรียก `_hideSub()` หลัง `await` งานของ Drift จึงไม่เคยล้ม

วิธีเลี่ยง: widget test ที่สร้างแอปเต็มหรือเรียก cubit ของค่าตั้ง ให้ตั้ง `SharedPreferences.setMockInitialValues({})` ใน `setUp` เสมอ

ตรวจซ้ำ:

```powershell
.\.fvm\flutter_sdk\bin\flutter.bat test test/features/today/presentation/today_page_test.dart
```

## อาการใกล้เคียง (2026-12-06): Timer ของ drift ที่ค้างหลังปิดฟอร์มนัด

อาการ: ระหว่างทำ pop-bento ticket 06 เทสต์แอปเต็มใน `time_widgets_test.dart` ที่เปิดแล้วปิดฟอร์มนัดล้มด้วยข้อความเดียวกัน log `Pending timers:` ชี้ว่าเป็น Timer ระยะศูนย์จาก `StreamQueryStore.markAsClosed` ← `ActiveOwner.bind.cleanup` ← `_EventFormSheetState.dispose`

สาเหตุที่ยืนยัน: drift ใช้ query ที่ SQL กับค่าเหมือนกันร่วมกัน และตั้ง `Timer.run` ไว้ปิด query ตอนผู้ฟังคนสุดท้ายเลิกฟัง ก่อน ticket 06 ฟอร์มกับ `DayCubit` ฟัง `watchByDate` ของวันเดียวกัน ปิดฟอร์มแล้ว query ยังมีผู้ฟังจึงไม่ตั้ง Timer ticket 06 เปลี่ยน `DayCubit` ไปฟังทั้งสัปดาห์ ฟอร์มจึงเป็นผู้ฟังคนสุดท้ายของ query รายวัน ปิดฟอร์มในเฟรมสุดท้ายของเทสต์แล้ว Timer ค้าง (บนเครื่องจริงไม่มีผล Timer เดินเอง)

แก้: ฟอร์มฟังผ่าน `DayCubit.watchDay` ซึ่งใช้ query ทั้งสัปดาห์ชุดเดียวกับ cubit แล้วกรองเหลือวันของฟอร์ม query จึงถูกใช้ร่วมกันอีกครั้งเมื่อวันในฟอร์มอยู่สัปดาห์ที่มุมมองวันเปิดอยู่ (กรณีปกติ) เทสต์ที่ตั้งใจเปิดฟอร์มค้างไว้ที่วันของสัปดาห์อื่นจนจบ ("เปลี่ยนวันในฟอร์มไปวันที่มีนัด" ซึ่งเป็นแบบนั้นเมื่อวันนี้เป็นวันอาทิตย์) ปิดฟอร์มแล้ว `tester.pump(Duration.zero)` ก่อนจบ

## ไฟล์ที่เกี่ยวข้อง

- [TodayCubit](../../lib/features/today/presentation/cubit/today_cubit.dart)
- [TodayPage](../../lib/features/today/presentation/pages/today_page.dart)
- [appTestWidgets](../../test/helpers/app_widget_fixture.dart)
- [Today cubit tests](../../test/features/today/presentation/today_cubit_test.dart)
- [Today page tests](../../test/features/today/presentation/today_page_test.dart)
- เคสเดียวกันกลุ่ม: [Widget test ค้างตอน teardown](flutter-widget-test-teardown-hang.md)

## การตรวจยืนยัน

```
.fvm/flutter_sdk/bin/flutter test --timeout 60s test/features/today
.fvm/flutter_sdk/bin/flutter test --coverage --timeout 60s
```

ผลรอบแก้ (2026-12-04): `test/features/today` 62 เทสต์ผ่าน · ทั้งชุดไม่มีข้อความ `Timer is still pending` (ผลทั้งชุดล่าสุดดูใน `docs/done-tickets/today-tickets/02-today-lens-and-four-slot-nav.md`)
